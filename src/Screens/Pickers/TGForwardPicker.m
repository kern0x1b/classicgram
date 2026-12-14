#import "TGForwardPicker.h"
#import "TGChatManagementService.h"
#import "TGForwardPickerListBridge.h"
#import "TGForwardPickerModels.h"
#import "TGForwardPickerRow.h"
#import "TGForwardPickerController.h"

#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TDError.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Contacts.h"
#import "TGClient+Files.h"
#import "TGChatService.h"
#import "TGContactsService.h"
#import "TGFileDownloadService.h"
#import "TGSettingsService.h"
#import "TGImageDecode.h"
#import "TGStringTruncation.h"
#import "TGStrings.h"
#import "TGTableCategoryHeaderData.h"
#import "TGTableChatRowData.h"
#import "TGTableMessageRowData.h"
#import "TGTableRow.h"
#import "TGContactName.h"
#import "TGUserStatusDerivation.h"
#import "TGTableSection.h"
#import "TGAlertView.h"
#import "TGTheme.h"
#import "UIViewController+TGListPopover.h"

static const NSInteger kTGForwardChatRowHeight = 73;
static const NSInteger kTGForwardContactRowHeight = 51;
static const CGFloat kTGForwardChatAvatarSide = 56.0f;
static const CGFloat kTGForwardContactAvatarSide = 40.0f;
static const CGFloat kTGForwardEmptyInset = 44.0f;
static const CGFloat kTGForwardEmptyMinimumHeight = 160.0f;
static const NSUInteger kFrequentRowLimit = 5;

static int64_t TGForwardRowId(id row) {
	return [row isKindOfClass:TDUser.class] ? ((TDUser *)row).identifier : [row[@"id"] longLongValue];
}

static NSNumber *TGForwardRowPhotoFileId(id row) {
	return [row isKindOfClass:TDUser.class] ? TGContactPhotoFileId(row) : row[@"photoFileId"];
}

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

static NSDictionary *TGForwardPickerRowForChat(TDChat *chat, int64_t savedId) {
	NSMutableDictionary *row = [NSMutableDictionary dictionaryWithCapacity:6];
	row[@"id"] = @(chat.identifier);
	row[@"title"] = TGChatTitle(chat, savedId);
	row[@"isGroup"] = @(TGChatIsGroup(chat));
	row[@"isChannel"] = @(TGChatIsChannel(chat));
	row[@"isSaved"] = @(TGChatIsSavedMessages(chat, savedId));
	NSNumber *photoFileId = TGChatPhotoFileId(chat, savedId);
	if (photoFileId)
		row[@"photoFileId"] = photoFileId;
	return row;
}

@interface TGForwardPicker () <TGForwardPickerListHandler>
@property (nonatomic, strong) TGForwardPickerListBridge *list;
@property (nonatomic, assign) NSInteger mode;
@property (nonatomic, strong) NSArray *chats;
@property (nonatomic, strong) NSArray *contacts;
@property (nonatomic, strong) NSArray *visibleRows;
@property (nonatomic, strong) NSArray *frequentChatIds;
@property (nonatomic, copy) NSString *query;
@property (nonatomic, copy) NSString *chatsQuery;
@property (nonatomic, copy) NSString *contactsQuery;
@property (nonatomic, assign) BOOL contactsLoaded;
@property (nonatomic, assign) BOOL picking;
@property (nonatomic, strong) NSMutableDictionary *avatars;
@property (nonatomic, strong) NSMutableSet *avatarsRequested;
@property (nonatomic, strong) NSMutableArray *pickedChatIds;
@property (nonatomic, strong) NSMutableArray *pickedUserIds;
@property (nonatomic, assign) CGFloat chatsOffset;
@property (nonatomic, assign) CGFloat contactsOffset;
@end

@implementation TGForwardPicker

- (instancetype)init {
	TGForwardPickerListBridge *list = [[TGForwardPickerListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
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
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self refreshRows];
}

#pragma mark - loading

- (void)loadModelsWithCompletion:(void (^)(TGForwardPickerModels *container, NSError *error))completion {
	self.mode = [self.requiredKind isEqualToString:@"user"] ? 1 : 0;
	__weak typeof(self) weakSelf = self;
	[TGChatService topChatsWithCompletion:^(NSArray *chats, TDError *error) {
		TGForwardPicker *strongSelf = weakSelf;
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
	[TGContactsService contactsWithCompletion:^(NSArray *users, TDError *error) {
		TGForwardPicker *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.contactsLoaded = YES;
		strongSelf.contacts = [strongSelf sortedContacts:users];
		if (strongSelf.mode == 1)
			[strongSelf refreshRows];
	}];
	if ([TGSettingsService chats].count == 0)
		[TGChatService loadChats];
	TGForwardPickerModels *container = [[TGForwardPickerModels alloc] init];
	container.models = [self buildModels];
	completion(container, nil);
}

#pragma mark - derived getters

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

- (NSArray *)modeTitles {
	return @[ TGStr_Conversation_ForwardChats(), TGStr_Conversation_ForwardContacts() ];
}

- (NSInteger)modeIndex {
	return self.mode;
}

- (NSArray *)sectionIndexTitles {
	if (self.mode == 0 || self.visibleRows.count == 0)
		return nil;
	NSMutableArray *titles = [NSMutableArray arrayWithObject:UITableViewIndexSearch];
	for (NSDictionary *group in [self letterGroups])
		[titles addObject:group[@"letter"]];
	return titles;
}

#pragma mark - rows

- (NSString *)trimmedQuery {
	return [self.query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (NSArray *)orderedChats {
	NSArray<TDChat *> *source = [TGSettingsService chats];
	if (![source isKindOfClass:NSArray.class])
		return [NSArray array];
	NSMutableArray *result = [NSMutableArray arrayWithCapacity:source.count + 1];
	NSMutableArray *saved = [NSMutableArray array];
	int64_t savedId = [TGSettingsService savedMessagesChatId];
	BOOL groupsOnly = [self.requiredKind isEqualToString:@"group"];
	BOOL channelsOnly = [self.requiredKind isEqualToString:@"channel"];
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
	[result replaceObjectsInRange:NSMakeRange(0, 0) withObjectsFromArray:saved];
	return result;
}

- (NSArray *)sortedContacts:(NSArray *)users {
	if (![users isKindOfClass:NSArray.class])
		return [NSArray array];
	NSMutableArray *clean = [NSMutableArray arrayWithCapacity:users.count];
	for (TDUser *user in users) {
		if (user.identifier != 0)
			[clean addObject:user];
	}
	[clean sortUsingComparator:^NSComparisonResult(TDUser *a, TDUser *b) {
		NSString *left = [self titleForContact:a];
		NSString *right = [self titleForContact:b];
		NSComparisonResult order = [left localizedCaseInsensitiveCompare:right];
		if (order != NSOrderedSame)
			return order;
		int64_t leftId = a.identifier;
		int64_t rightId = b.identifier;
		if (leftId == rightId)
			return NSOrderedSame;
		return (leftId < rightId) ? NSOrderedAscending : NSOrderedDescending;
	}];
	return clean;
}

- (NSString *)titleForContact:(TDUser *)user {
	NSString *first = user.firstName;
	NSString *last = user.lastName;
	if (first.length == 0 && last.length == 0) {
		NSString *username = user.usernames.activeUsernames.firstObject;
		if (username.length)
			return [NSString stringWithFormat:@"@%@", username];
		NSString *phone = user.phoneNumber;
		if (phone.length)
			return phone;
		return TGStr_Attachment_Contact();
	}
	if (last.length == 0)
		return first;
	if (first.length == 0)
		return last;
	return [NSString stringWithFormat:@"%@ %@", first, last];
}

- (NSString *)titleForRow:(id)row {
	if (self.mode == 0) {
		int64_t savedId = [TGSettingsService savedMessagesChatId];
		if (savedId != 0 && TGForwardRowId(row) == savedId)
			return TGSavedMessagesTitle();
		NSString *title = row[@"title"];
		return [title isKindOfClass:NSString.class] && title.length ? title : TGStr_ChatList_UnnamedChat();
	}
	return [self titleForContact:row];
}

- (NSString *)letterForRow:(id)row {
	NSString *name = [self titleForRow:row];
	NSString *letter = name.length ? [TGSafeFirstCharacter(name) uppercaseString] : @"#";
	unichar first = [letter characterAtIndex:0];
	if (!((first >= 'A' && first <= 'Z') || (first >= 0x0410 && first <= 0x042f)))
		letter = @"#";
	return letter;
}

- (NSArray *)letterGroups {
	NSMutableArray *groups = [NSMutableArray array];
	NSString *currentLetter = nil;
	NSMutableArray *current = nil;
	for (id row in self.visibleRows) {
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

- (NSArray *)frequentRows {
	if (self.mode != 0 || [self trimmedQuery].length || self.frequentChatIds.count == 0)
		return nil;
	NSMutableArray *frequent = [NSMutableArray array];
	for (NSNumber *chatId in self.frequentChatIds) {
		for (id row in self.visibleRows) {
			if (TGForwardRowId(row) == chatId.longLongValue) {
				[frequent addObject:row];
				break;
			}
		}
	}
	return frequent.count < 2 ? nil : frequent;
}

- (BOOL)row:(id)row matchesQuery:(NSString *)query {
	if (query.length == 0)
		return YES;
	NSMutableArray *fields = [NSMutableArray array];
	[fields addObject:[self titleForRow:row]];
	if (self.mode == 1) {
		TDUser *user = row;
		[fields addObjectsFromArray:@[ user.firstName, user.lastName, user.phoneNumber ]];
		NSString *username = user.usernames.activeUsernames.firstObject;
		if (username)
			[fields addObject:username];
	}
	for (id field in fields) {
		if (![field isKindOfClass:NSString.class] || [field length] == 0)
			continue;
		if ([field rangeOfString:query options:NSCaseInsensitiveSearch].location != NSNotFound)
			return YES;
	}
	return NO;
}

- (TGTableChatRowData *)rowDataFor:(id)row {
	BOOL contact = self.mode == 1;
	NSNumber *fileId = TGForwardRowPhotoFileId(row);
	NSString *title = [self titleForRow:row];
	TGTableChatRowData *data = [[TGTableChatRowData alloc] init];
	data.compact = contact;
	data.title = title;
	data.initials = title.length ? [TGSafeFirstCharacter(title) uppercaseString] : @"?";
	data.colourId = TGForwardRowId(row);
	data.photo = [fileId isKindOfClass:NSNumber.class] ? self.avatars[fileId] : nil;
	data.checked = self.allowsMultiplePicks && [self isRowPicked:row];
	if (contact) {
		TDUser *user = row;
		NSString *first = user.firstName;
		NSString *last = user.lastName;
		if (first.length && last.length) {
			data.title = first;
			data.titleSecond = last;
		}
		TGUserPresence *presence = [TGUserPresence presenceForStatus:user.status];
		data.preview = presence.text;
		data.previewStyle = presence.isOnline ? TGTableChatRowPreviewAccent : TGTableChatRowPreviewMuted;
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

- (TGTableMessageRowData *)messageRowData {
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
	return data;
}

- (TGForwardPickerRow *)rowFor:(id)row prefix:(NSString *)prefix sectionKey:(NSString *)sectionKey sectionTitle:(NSString *)sectionTitle first:(BOOL)first {
	NSInteger height = (self.mode == 1) ? kTGForwardContactRowHeight : kTGForwardChatRowHeight;
	NSString *identifier = [NSString stringWithFormat:@"%@_%lld", prefix, TGForwardRowId(row)];
	return [TGForwardPickerRow chatRowWithIdentifier:identifier
										  sectionKey:sectionKey
										sectionTitle:sectionTitle
										sectionFirst:first
											 rowData:[self rowDataFor:row]
											  height:height
											  source:row];
}

- (NSArray *)buildModels {
	if (self.visibleRows.count == 0) {
		CGFloat available = self.isViewLoaded ? self.tableView.bounds.size.height - kTGForwardEmptyInset : 0;
		NSInteger height = (NSInteger)MAX(kTGForwardEmptyMinimumHeight, available);
		return @[ [TGForwardPickerRow emptyRowWithData:[self messageRowData] height:height] ];
	}
	NSMutableArray *models = [NSMutableArray array];
	if (self.mode == 1) {
		NSArray *groups = [self letterGroups];
		for (NSUInteger index = 0; index < groups.count; index++) {
			NSDictionary *group = groups[index];
			NSString *letter = group[@"letter"];
			for (id row in group[@"rows"])
				[models addObject:[self rowFor:row prefix:@"contact" sectionKey:letter sectionTitle:letter first:(index == 0)]];
		}
		return models;
	}
	NSArray *frequent = [self frequentRows];
	if (!frequent) {
		for (id row in self.visibleRows)
			[models addObject:[self rowFor:row prefix:@"chat" sectionKey:@"chats" sectionTitle:@"" first:NO]];
		return models;
	}
	NSMutableArray *rest = [NSMutableArray arrayWithCapacity:self.visibleRows.count];
	for (id row in self.visibleRows) {
		if (![frequent containsObject:row])
			[rest addObject:row];
	}
	for (id row in frequent)
		[models addObject:[self rowFor:row prefix:@"recent" sectionKey:@"recent"
						sectionTitle:TGStr_DialogList_SearchSectionRecent() first:YES]];
	for (id row in rest)
		[models addObject:[self rowFor:row prefix:@"chat" sectionKey:@"chats" sectionTitle:@"" first:NO]];
	return models;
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
		for (id row in source) {
			if ([self row:row matchesQuery:query])
				[filtered addObject:row];
		}
		self.visibleRows = filtered;
	}
	[self fetchMissingAvatars];
	self.list.models = [self buildModels];
	[self refreshScreen];
}

#pragma mark - avatars

- (void)fetchMissingAvatars {
	__weak typeof(self) weakSelf = self;
	CGFloat side = (self.mode == 0) ? kTGForwardChatAvatarSide : kTGForwardContactAvatarSide;
	for (id row in self.visibleRows) {
		NSNumber *fileId = TGForwardRowPhotoFileId(row);
		if (![fileId isKindOfClass:NSNumber.class])
			continue;
		if (self.avatars[fileId] || [self.avatarsRequested containsObject:fileId])
			continue;
		[self.avatarsRequested addObject:fileId];
		[TGFileDownloadService downloadFile:[fileId longLongValue] completion:^(NSString *path) {
			TGForwardPicker *strongSelf = weakSelf;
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
					TGForwardPicker *innerSelf = weakSelf;
					if (!innerSelf || !image)
						return;
					innerSelf.avatars[fileId] = image;
					innerSelf.list.models = [innerSelf buildModels];
					[innerSelf refreshScreen];
				});
			});
		}];
	}
}

#pragma mark - picking state

- (NSUInteger)pickedCount {
	return self.pickedChatIds.count + self.pickedUserIds.count;
}

- (NSMutableArray *)pickedListForCurrentMode {
	return (self.mode == 1) ? self.pickedUserIds : self.pickedChatIds;
}

- (BOOL)isRowPicked:(id)row {
	return [[self pickedListForCurrentMode] containsObject:@(TGForwardRowId(row))];
}

- (void)togglePick:(int64_t)rowId {
	if (rowId == 0)
		return;
	NSNumber *value = @(rowId);
	NSMutableArray *picked = [self pickedListForCurrentMode];
	if ([picked containsObject:value])
		[picked removeObject:value];
	else
		[picked addObject:value];
	self.list.models = [self buildModels];
	[self refreshScreen];
}

#pragma mark - events

- (void)selectModel:(TGForwardPickerRow *)row {
	id source = row.source;
	if (!source)
		return;
	int64_t rowId = TGForwardRowId(source);
	if (rowId == 0)
		return;
	if (self.allowsMultiplePicks) {
		[self togglePick:rowId];
		return;
	}
	NSString *title = [self titleForRow:source];
	BOOL quoted = (self.mode == 0) && [source[@"isGroup"] boolValue];
	NSString *message = quoted
		? TGStr_Chat_ForwardToQuoted(title)
		: TGStr_Chat_ForwardTo(title);
	BOOL isContact = (self.mode == 1);
	__weak typeof(self) weakSelf = self;
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:nil message:message
			   cancelButtonTitle:TGStr_Common_Cancel()
				   okButtonTitle:TGStr_Conversation_ForwardTitle()
			 completionBlock:^(bool okButtonPressed) {
				 TGForwardPicker *strongSelf = weakSelf;
				 if (!strongSelf || !okButtonPressed)
					 return;
				 if (isContact)
					 [strongSelf resolvePrivateChatForUser:rowId];
				 else
					 [strongSelf confirmSendableChat:rowId];
			 }];
	[alert show];
}

- (void)searchChanged:(NSString *)text {
	self.query = text;
	[self refreshRows];
}

- (void)selectMode:(NSInteger)mode {
	if (self.mode == mode)
		return;
	if (self.mode == 0)
		self.chatsOffset = self.tableView.contentOffset.y;
	else
		self.contactsOffset = self.tableView.contentOffset.y;
	if (self.mode == 0)
		self.chatsQuery = self.query;
	else
		self.contactsQuery = self.query;
	self.mode = mode;
	self.query = (mode == 0) ? self.chatsQuery : self.contactsQuery;
	[self setSearchText:self.query];
	[self refreshRows];
	CGFloat offset = (mode == 0) ? self.chatsOffset : self.contactsOffset;
	[self.tableView setContentOffset:CGPointMake(0, offset) animated:NO];
}

- (void)cancelPressed {
	[self.view endEditing:YES];
	[self tg_dismissListControllerAnimated:YES completion:nil];
}

- (void)donePressed {
	[self finishMultiplePicks];
}

#pragma mark - picking flows

- (void)finishMultiplePicks {
	if (self.picking || ![self pickedCount])
		return;
	self.picking = YES;
	NSMutableArray *chats = [self.pickedChatIds mutableCopy];
	NSMutableArray *users = [self.pickedUserIds mutableCopy];
	[self resolveContacts:users into:chats];
}

- (void)resolveContacts:(NSMutableArray *)users into:(NSMutableArray *)chats {
	if (!users.count) {
		[self checkSendableChats:chats from:0];
		return;
	}
	NSNumber *next = [users objectAtIndex:0];
	[users removeObjectAtIndex:0];
	__weak typeof(self) weakSelf = self;
	[TGContactsService privateChatWithUser:[next longLongValue] completion:^(int64_t chatId, TDError *error) {
		TGForwardPicker *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (chatId != 0 && ![chats containsObject:@(chatId)])
			[chats addObject:@(chatId)];
		[strongSelf resolveContacts:users into:chats];
	}];
}

- (NSString *)titleOfChatId:(int64_t)chatId {
	int64_t savedId = [TGSettingsService savedMessagesChatId];
	if (savedId != 0 && chatId == savedId)
		return TGSavedMessagesTitle();
	for (NSDictionary *row in self.chats) {
		if (![row isKindOfClass:NSDictionary.class] || [row[@"id"] longLongValue] != chatId)
			continue;
		NSString *title = row[@"title"];
		return [title isKindOfClass:NSString.class] ? title : nil;
	}
	return nil;
}

- (void)checkSendableChats:(NSMutableArray *)chats from:(NSUInteger)index {
	if (index >= chats.count) {
		self.picking = NO;
		if (!chats.count) {
			[self showFailure:TGStr_ForwardPicker_CouldNotOpenChatWithContact()];
			return;
		}
		[self finishWithChats:chats];
		return;
	}
	int64_t chatId = [[chats objectAtIndex:index] longLongValue];
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService canSendInChat:chatId completion:^(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error) {
		TGForwardPicker *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (canSend && !error && slowModeSecondsRemaining <= 0) {
			[strongSelf checkSendableChats:chats from:index + 1];
			return;
		}
		strongSelf.picking = NO;
		NSString *name = [strongSelf titleOfChatId:chatId];
		NSString *where = name.length
			? [NSString stringWithFormat:@"\"%@\"", name]
			: (isChannel ? TGStr_ForwardPicker_ThatChannel() : TGStr_ForwardPicker_OneOfTheChatsYouPicked());
		if (canSend && slowModeSecondsRemaining > 0) {
			NSInteger seconds = MAX(slowModeSecondsRemaining, (NSInteger)1);
			[strongSelf showFailure:TGStr_ForwardPicker_SlowModeWaitInChatFormat(where, TGStr_MessageTimer_Seconds(seconds))];
			return;
		}
		[strongSelf showFailure:(isChannel
			? TGStr_ForwardPicker_CantPostIn(where)
			: TGStr_ForwardPicker_CantSendMessagesIn(where))];
	}];
}

- (void)resolvePrivateChatForUser:(int64_t)userId {
	self.picking = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(10 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{ weakSelf.picking = NO; });
	[TGContactsService privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
		TGForwardPicker *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.picking = NO;
		if (chatId == 0) {
			[strongSelf showFailure:TGStr_ForwardPicker_CouldNotOpenChatWithContact()];
			return;
		}
		[strongSelf finishWithChat:chatId];
	}];
}

- (void)confirmSendableChat:(int64_t)chatId {
	self.picking = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(10 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{ weakSelf.picking = NO; });
	[TGChatManagementService canSendInChat:chatId completion:^(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error) {
		TGForwardPicker *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.picking = NO;
		if (!canSend || error) {
			[strongSelf showFailure:isChannel
				? TGStr_ForwardPicker_CantPostInThisChannel()
				: TGStr_ForwardPicker_CantSendMessagesHere()];
			return;
		}
		[strongSelf finishWithChat:chatId];
	}];
}

- (void)finishWithChat:(int64_t)chatId {
	[self finishWithChats:@[ @(chatId) ]];
}

- (void)finishWithChats:(NSArray *)chatIds {
	void (^picked)(NSArray *) = self.onPicked;
	self.onPicked = nil;
	if (picked && chatIds.count)
		picked(chatIds);
	if (self.navigationController.topViewController == self &&
		self.navigationController.viewControllers.count > 1) {
		[self.navigationController popViewControllerAnimated:YES];
		return;
	}
	[self tg_dismissListControllerAnimated:YES completion:nil];
}

- (void)showFailure:(NSString *)message {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:nil message:message
										  cancelButtonTitle:TGStr_Common_OK()
											  okButtonTitle:nil
											completionBlock:nil];
	[alert show];
}

@end
