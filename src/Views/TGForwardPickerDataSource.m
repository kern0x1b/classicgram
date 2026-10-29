#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TDError.h"
#import "TGForwardPickerDataSourceInternal.h"

#import "TGClient+ChatList.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Contacts.h"
#import "TGClient+Files.h"
#import "TGForwardPicker.h"
#import "TGImageDecode.h"
#import "TGStringTruncation.h"
#import "TGStrings.h"
#import "TGTableCategoryHeaderData.h"
#import "TGTableChatRowData.h"
#import "TGTableMessageRowData.h"
#import "TGTableRow.h"
#import "TGTableSection.h"

static const NSInteger kTGForwardChatRowHeight = 73;
static const NSInteger kTGForwardContactRowHeight = 51;
static const CGFloat kTGForwardChatAvatarSide = 56.0f;
static const CGFloat kTGForwardContactAvatarSide = 40.0f;
static const CGFloat kTGForwardHeaderHeight = 25.0f;
static const CGFloat kTGForwardEmptyInset = 88.0f;
static const CGFloat kTGForwardEmptyMinimumHeight = 160.0f;
static const NSUInteger kFrequentRowLimit = 5;

static NSString *TGForwardWeekdayShort(int wday) {
	if (wday < 0)
		wday = 0;
	if (wday > 6)
		wday = 6;
	if (wday == 0)
		wday = 6;
	else
		wday--;
	NSArray *names = @[
		TGStr_Weekday_ShortMonday(),
		TGStr_Weekday_ShortTuesday(),
		TGStr_Weekday_ShortWednesday(),
		TGStr_Weekday_ShortThursday(),
		TGStr_Weekday_ShortFriday(),
		TGStr_Weekday_ShortSaturday(),
		TGStr_Weekday_ShortSunday(),
	];
	return names[(NSUInteger)wday];
}

static NSString *TGForwardDateString(NSTimeInterval unix) {
	if (unix <= 0)
		return @"";

	time_t t = (time_t)unix;
	struct tm timeinfo;
	localtime_r(&t, &timeinfo);

	time_t now;
	time(&now);
	struct tm nowinfo;
	localtime_r(&now, &nowinfo);

	if (timeinfo.tm_year != nowinfo.tm_year)
		return [NSString stringWithFormat:@"%d.%02d.%02d", timeinfo.tm_mday,
			timeinfo.tm_mon + 1, timeinfo.tm_year - 100];

	NSInteger dayDiff = timeinfo.tm_yday - nowinfo.tm_yday;
	if (dayDiff == 0)
		return [NSString stringWithFormat:@"%02d:%02d", timeinfo.tm_hour, timeinfo.tm_min];
	if (dayDiff > -7 && dayDiff <= -1)
		return TGForwardWeekdayShort(timeinfo.tm_wday);
	return [NSString stringWithFormat:@"%d.%02d.%02d", timeinfo.tm_mday,
		timeinfo.tm_mon + 1, timeinfo.tm_year - 100];
}

@implementation TGForwardPickerDataSource

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
	_mode = 0;
	_chats = [NSArray array];
	_contacts = [NSArray array];
	_visibleRows = [NSArray array];
	_frequentChatIds = [NSArray array];
	_query = @"";
	_chatsQuery = @"";
	_contactsQuery = @"";
	_avatars = [[NSMutableDictionary alloc] init];
	_avatarsRequested = [[NSMutableSet alloc] init];
	_pickedChatIds = [[NSMutableArray alloc] init];
	_pickedUserIds = [[NSMutableArray alloc] init];
	return self;
}

- (void)loadSources {
	self.mode = [self.controller.requiredKind isEqualToString:@"user"] ? 1 : 0;

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] topChatsWithCompletion:^(NSArray *chats, TDError *error) {
		TGForwardPickerDataSource *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		NSMutableArray *ids = [NSMutableArray array];
		for (TDChat *chat in chats) {
			if (ids.count >= kFrequentRowLimit)
				break;
			[ids addObject:@(chat.identifier)];
		}
		strongSelf.frequentChatIds = ids;
		[strongSelf refreshRows];
	}];
	[[TGClient shared] contactsWithCompletion:^(NSArray *users, TDError *error) {
		TGForwardPickerDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.contactsLoaded = YES;
		strongSelf.contacts = [strongSelf sortedContacts:users];
		if (strongSelf.mode == 1)
			[strongSelf refreshRows];
	}];

	if ([TGClient shared].chats.count == 0)
		[[TGClient shared] loadChats];
	[self refreshRows];
}

- (void)reloadRows {
	[self refreshRows];
}

- (void)selectMode:(NSInteger)mode {
	if (self.mode == mode)
		return;
	if (self.mode == 0)
		self.chatsQuery = self.query;
	else
		self.contactsQuery = self.query;
	self.mode = mode;
	self.query = (mode == 0) ? self.chatsQuery : self.contactsQuery;
	[self.controller setSearchText:self.query];
	[self refreshRows];
}

- (NSString *)screenTitle {
	return TGStr_Conversation_ForwardTitle();
}

- (NSString *)doneTitle {
	NSUInteger count = [self pickedCount];
	return count ? TGStr_ForwardPicker_ForwardCount((unsigned long)count) : TGStr_Conversation_ForwardTitle();
}

- (BOOL)canFinish {
	return [self pickedCount] > 0;
}

- (BOOL)allowsMultiplePicks {
	return self.controller.allowsMultiplePicks;
}

- (void)cancelPressed {
	[self.controller.view endEditing:YES];
	[self.controller dismissViewControllerAnimated:YES completion:nil];
}

- (void)donePressed {
	[self finishMultiplePicks];
}

- (void)searchChanged:(NSString *)text {
	self.query = text ?: @"";
	[self refreshRows];
}

- (NSArray *)pickerSections {
	if (self.visibleRows.count == 0)
		return @[ [self messageSection] ];
	if (self.mode == 1)
		return [self contactSections];
	return [self chatSections];
}

- (NSArray *)sectionIndexTitles {
	if (self.mode == 0 || self.visibleRows.count == 0)
		return nil;
	NSMutableArray *titles = [NSMutableArray arrayWithObject:UITableViewIndexSearch];
	for (NSDictionary *group in [self letterGroups])
		[titles addObject:group[@"letter"]];
	return titles;
}

- (void)refreshRows {
	if (self.mode == 0)
		self.chats = [self orderedChats];

	NSArray *source = (self.mode == 0) ? self.chats : self.contacts;
	NSString *query = [self trimmedQuery];
	if (query.length == 0) {
		self.visibleRows = source;
	} else {
		NSMutableArray *filtered = [NSMutableArray arrayWithCapacity:source.count];
		for (NSDictionary *row in source) {
			if ([self row:row matchesQuery:query])
				[filtered addObject:row];
		}
		self.visibleRows = filtered;
	}

	[self fetchMissingAvatars];
	[self redrawIfLoaded];
}

- (void)redrawIfLoaded {
	TGForwardPicker *controller = self.controller;
	if (controller.isViewLoaded)
		[controller refreshScreen];
}

- (NSString *)trimmedQuery {
	return [self.query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (TGTableSection *)messageSection {
	BOOL searching = [self trimmedQuery].length > 0;
	UIImage *image = nil;
	NSString *title = nil;
	NSString *text = @"";
	if (searching) {
		title = TGStr_ChatList_Search_NoResults();
	} else if (self.mode == 1) {
		title = self.contactsLoaded ? TGStr_ForwardPicker_YouHaveNoContactsYet() : TGStr_Channel_NotificationLoading();
		text = self.contactsLoaded ? TGStr_ForwardPicker_PeopleFromYourAddressBookWho() : @"";
	} else {
		image = [UIImage imageNamed:@"NoMessages.png"];
		title = TGStr_DialogList_NoMessagesTitle();
		text = TGStr_DialogList_NoMessagesText();
	}

	TGTableMessageRowData *data = [[TGTableMessageRowData alloc] init];
	data.image = image;
	data.title = title;
	data.text = text;

	CGFloat available = self.controller.isViewLoaded ? self.controller.tableView.bounds.size.height - kTGForwardEmptyInset : 0;
	NSInteger height = (NSInteger)MAX(kTGForwardEmptyMinimumHeight, available);
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"empty" header:nil footer:nil];
	[section addRow:[TGTableRow componentRowWithIdentifier:@"empty" height:height data:data]];
	return section;
}

- (NSArray *)chatSections {
	NSArray *frequent = [self frequentRows];
	if (!frequent) {
		TGTableSection *section = [TGTableSection sectionWithIdentifier:@"chats" header:nil footer:nil];
		[section addRows:[self rowsFor:self.visibleRows prefix:@"chat"]];
		return @[ section ];
	}

	NSMutableArray *rest = [NSMutableArray arrayWithCapacity:self.visibleRows.count];
	for (NSDictionary *row in self.visibleRows) {
		if (![frequent containsObject:row])
			[rest addObject:row];
	}

	TGTableSection *recent = [TGTableSection sectionWithIdentifier:@"recent" header:nil footer:nil];
	recent.headerSlotData = [self categoryHeaderWithTitle:TGStr_DialogList_SearchSectionRecent() first:YES];
	recent.headerSlotHeight = kTGForwardHeaderHeight;
	[recent addRows:[self rowsFor:frequent prefix:@"recent"]];

	NSMutableArray *sections = [NSMutableArray arrayWithObject:recent];
	if (rest.count) {
		TGTableSection *others = [TGTableSection sectionWithIdentifier:@"chats" header:nil footer:nil];
		[others addRows:[self rowsFor:rest prefix:@"chat"]];
		[sections addObject:others];
	}
	return sections;
}

- (NSArray *)contactSections {
	NSArray *groups = [self letterGroups];
	NSMutableArray *sections = [NSMutableArray arrayWithCapacity:groups.count];
	for (NSUInteger index = 0; index < groups.count; index++) {
		NSDictionary *group = groups[index];
		TGTableSection *section = [TGTableSection sectionWithIdentifier:group[@"letter"]
																 header:nil
																 footer:nil];
		section.headerSlotData = [self categoryHeaderWithTitle:group[@"letter"] first:(index == 0)];
		section.headerSlotHeight = kTGForwardHeaderHeight;
		[section addRows:[self rowsFor:group[@"rows"] prefix:@"contact"]];
		[sections addObject:section];
	}
	return sections;
}

- (NSArray *)letterGroups {
	NSMutableArray *groups = [NSMutableArray array];
	NSString *currentLetter = nil;
	NSMutableArray *current = nil;
	for (NSDictionary *row in self.visibleRows) {
		NSString *letter = [self letterForRow:row];
		if (!currentLetter || ![letter isEqualToString:currentLetter]) {
			currentLetter = letter;
			current = [NSMutableArray array];
			[groups addObject:@{@"letter" : letter, @"rows" : current}];
		}
		[current addObject:row];
	}
	return groups;
}

- (NSString *)letterForRow:(NSDictionary *)row {
	NSString *name = [self titleForRow:row];
	NSString *letter = name.length ? [TGSafeFirstCharacter(name) uppercaseString] : @"#";
	unichar first = [letter characterAtIndex:0];
	if (!((first >= 'A' && first <= 'Z') || (first >= 0x0410 && first <= 0x042f)))
		letter = @"#";
	return letter;
}

- (NSArray *)frequentRows {
	if (self.mode != 0 || [self trimmedQuery].length || self.frequentChatIds.count == 0)
		return nil;
	NSMutableArray *frequent = [NSMutableArray array];
	for (NSNumber *chatId in self.frequentChatIds) {
		for (NSDictionary *row in self.visibleRows) {
			if ([row[@"id"] isEqual:chatId]) {
				[frequent addObject:row];
				break;
			}
		}
	}
	return frequent.count < 2 ? nil : frequent;
}

- (TGTableCategoryHeaderData *)categoryHeaderWithTitle:(NSString *)title first:(BOOL)first {
	TGTableCategoryHeaderData *data = [[TGTableCategoryHeaderData alloc] init];
	data.title = title;
	data.first = first;
	return data;
}

- (NSArray *)rowsFor:(NSArray *)rows prefix:(NSString *)prefix {
	NSInteger height = (self.mode == 1) ? kTGForwardContactRowHeight : kTGForwardChatRowHeight;
	NSMutableArray *result = [NSMutableArray arrayWithCapacity:rows.count];
	__weak typeof(self) weakSelf = self;
	for (NSDictionary *row in rows) {
		NSString *identifier = [NSString stringWithFormat:@"%@_%lld", prefix, [row[@"id"] longLongValue]];
		TGTableRow *tableRow = [TGTableRow componentRowWithIdentifier:identifier height:height data:[self rowDataFor:row]];
		[result addObject:[tableRow tappedWith:^{
			[weakSelf pickRow:row];
		}]];
	}
	return result;
}

- (TGTableChatRowData *)rowDataFor:(NSDictionary *)row {
	BOOL contact = self.mode == 1;
	NSNumber *fileId = row[@"photoFileId"];
	NSString *title = [self titleForRow:row];

	TGTableChatRowData *data = [[TGTableChatRowData alloc] init];
	data.compact = contact;
	data.title = title;
	data.initials = title.length ? [TGSafeFirstCharacter(title) uppercaseString] : @"?";
	data.colourId = [row[@"id"] longLongValue];
	data.photo = [fileId isKindOfClass:NSNumber.class] ? self.avatars[fileId] : nil;
	data.checked = self.controller.allowsMultiplePicks && [self isRowPicked:row];

	if (contact) {
		NSString *first = [row[@"first_name"] isKindOfClass:NSString.class] ? row[@"first_name"] : @"";
		NSString *last = [row[@"last_name"] isKindOfClass:NSString.class] ? row[@"last_name"] : @"";
		if (first.length && last.length) {
			data.title = first;
			data.titleSecond = last;
		}
		NSString *status = row[@"statusText"];
		data.preview = [status isKindOfClass:NSString.class] ? status : @"";
		data.previewStyle = [row[@"isOnline"] boolValue] ? TGTableChatRowPreviewAccent : TGTableChatRowPreviewMuted;
	} else {
		NSString *text = row[@"text"];
		data.preview = [text isKindOfClass:NSString.class] ? text : @"";
		data.date = TGForwardDateString([row[@"date"] doubleValue]);
		data.group = [row[@"isGroup"] boolValue];
		data.saved = [row[@"isSaved"] boolValue];
		data.previewStyle = TGTableChatRowPreviewSecondary;
	}
	return data;
}

- (NSUInteger)pickedCount {
	return self.pickedChatIds.count + self.pickedUserIds.count;
}

- (NSMutableArray *)pickedListForCurrentMode {
	return (self.mode == 1) ? self.pickedUserIds : self.pickedChatIds;
}

- (BOOL)isRowPicked:(NSDictionary *)row {
	NSNumber *rowId = [row[@"id"] isKindOfClass:NSNumber.class] ? row[@"id"] : nil;
	if (!rowId)
		return NO;
	return [[self pickedListForCurrentMode] containsObject:rowId];
}

- (void)fetchMissingAvatars {
	__weak typeof(self) weakSelf = self;
	CGFloat side = (self.mode == 0) ? kTGForwardChatAvatarSide : kTGForwardContactAvatarSide;
	for (NSDictionary *row in self.visibleRows) {
		NSNumber *fileId = row[@"photoFileId"];
		if (![fileId isKindOfClass:NSNumber.class])
			continue;
		if (self.avatars[fileId] || [self.avatarsRequested containsObject:fileId])
			continue;
		[self.avatarsRequested addObject:fileId];

		[[TGClient shared] downloadFile:[fileId longLongValue] completion:^(NSString *path) {
			TGForwardPickerDataSource *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (!path) {
				[strongSelf.avatarsRequested removeObject:fileId];
				return;
			}
			dispatch_async(TGImageDecodeQueue(), ^{
				UIImage *image = TGDecodeSquareThumbnail(path, side);
				if (!image)
					image = [UIImage imageWithContentsOfFile:path];
				dispatch_async(dispatch_get_main_queue(), ^{
					TGForwardPickerDataSource *innerSelf = weakSelf;
					if (!innerSelf || !image)
						return;
					innerSelf.avatars[fileId] = image;
					[innerSelf redrawIfLoaded];
				});
			});
		}];
	}
}

- (BOOL)row:(NSDictionary *)row matchesQuery:(NSString *)query {
	if (query.length == 0)
		return YES;

	NSMutableArray *fields = [NSMutableArray array];
	[fields addObject:[self titleForRow:row]];
	if (self.mode == 1) {
		NSArray *keys = [NSArray arrayWithObjects:@"first_name", @"last_name",
			@"username", @"phone", nil];
		for (NSString *key in keys) {
			id value = row[key];
			if ([value isKindOfClass:NSString.class])
				[fields addObject:value];
		}
	}
	for (id field in fields) {
		if (![field isKindOfClass:NSString.class] || [field length] == 0)
			continue;
		if ([field rangeOfString:query options:NSCaseInsensitiveSearch].location != NSNotFound)
			return YES;
	}
	return NO;
}

static NSDictionary *TGForwardPickerRowForChat(TDChat *chat, int64_t savedId) {
	NSMutableDictionary *row = [NSMutableDictionary dictionaryWithCapacity:6];
	row[@"id"] = @(chat.identifier);
	row[@"title"] = TGChatTitle(chat, savedId) ?: @"";
	row[@"isGroup"] = @(TGChatIsGroup(chat));
	row[@"isChannel"] = @(TGChatIsChannel(chat));
	row[@"isSaved"] = @(TGChatIsSavedMessages(chat, savedId));
	NSNumber *photoFileId = TGChatPhotoFileId(chat, savedId);
	if (photoFileId)
		row[@"photoFileId"] = photoFileId;
	return row;
}

- (NSArray *)orderedChats {
	NSArray<TDChat *> *source = [TGClient shared].chats;
	if (![source isKindOfClass:NSArray.class])
		return [NSArray array];

	NSMutableArray *result = [NSMutableArray arrayWithCapacity:source.count + 1];
	NSMutableArray *saved = [NSMutableArray array];
	int64_t savedId = [[TGClient shared] savedMessagesChatId];
	BOOL groupsOnly = [self.controller.requiredKind isEqualToString:@"group"];
	BOOL channelsOnly = [self.controller.requiredKind isEqualToString:@"channel"];
	for (TDChat *chat in source) {
		if (groupsOnly && (!TGChatIsGroup(chat) || TGChatIsChannel(chat)))
			continue;
		if (channelsOnly && !TGChatIsChannel(chat))
			continue;
		NSDictionary *row = TGForwardPickerRowForChat(chat, savedId);
		if (savedId != 0 && chat.identifier == savedId)
			[saved addObject:row];
		else
			[result addObject:row];
	}
	if (!groupsOnly && saved.count == 0 && savedId != 0)
		[saved addObject:[NSDictionary dictionaryWithObjectsAndKeys:
								 [NSNumber numberWithLongLong:savedId], @"id",
							 TGSavedMessagesTitle(), @"title",
							 [NSNumber numberWithBool:YES], @"isSaved", nil]];
	[result replaceObjectsInRange:NSMakeRange(0, 0)
			 withObjectsFromArray:saved];
	return result;
}

- (NSArray *)sortedContacts:(NSArray *)users {
	if (![users isKindOfClass:NSArray.class])
		return [NSArray array];

	NSMutableArray *clean = [NSMutableArray arrayWithCapacity:users.count];
	for (NSDictionary *user in users) {
		if ([user isKindOfClass:NSDictionary.class] && [user[@"id"] longLongValue] != 0)
			[clean addObject:user];
	}
	[clean sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
		NSString *left = [self titleForContact:a];
		NSString *right = [self titleForContact:b];
		NSComparisonResult order = [left localizedCaseInsensitiveCompare:right];
		if (order != NSOrderedSame)
			return order;
		int64_t leftId = [a[@"id"] longLongValue];
		int64_t rightId = [b[@"id"] longLongValue];
		if (leftId == rightId)
			return NSOrderedSame;
		return (leftId < rightId) ? NSOrderedAscending : NSOrderedDescending;
	}];
	return clean;
}

- (NSString *)titleForRow:(NSDictionary *)row {
	if (self.mode == 0) {
		int64_t savedId = [[TGClient shared] savedMessagesChatId];
		if (savedId != 0 && [row[@"id"] longLongValue] == savedId)
			return TGSavedMessagesTitle();
		NSString *title = row[@"title"];
		return [title isKindOfClass:NSString.class] && title.length ? title : TGStr_ChatList_UnnamedChat();
	}
	return [self titleForContact:row];
}

- (NSString *)titleForContact:(NSDictionary *)row {
	NSString *first = [row[@"first_name"] isKindOfClass:NSString.class] ? row[@"first_name"] : @"";
	NSString *last = [row[@"last_name"] isKindOfClass:NSString.class] ? row[@"last_name"] : @"";
	if (first.length == 0 && last.length == 0) {
		NSString *username = row[@"username"];
		if ([username isKindOfClass:NSString.class] && username.length)
			return [NSString stringWithFormat:@"@%@", username];
		NSString *phone = row[@"phone"];
		if ([phone isKindOfClass:NSString.class] && phone.length)
			return phone;
		return TGStr_Attachment_Contact();
	}
	if (last.length == 0)
		return first;
	if (first.length == 0)
		return last;
	return [NSString stringWithFormat:@"%@ %@", first, last];
}

@end
