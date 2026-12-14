#import "TGFolderEditorInternal.h"
#import "TGFolderEditorListBridge.h"
#import "TGFolderEditorModels.h"
#import "TGFolderEditorFields.h"
#import "TDLib.h"
#import "TGTableRow.h"
#import "TGTableSection.h"
#import "TGTableScreen.h"
#import "TGTableColourSwatchData.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"

static const unsigned int kFolderTagColours[7] = {
	0xe15052, 0xe0802b, 0xa05ff3, 0x27a910, 0x27acce, 0x3391d4, 0xdd4371};

@interface TGFolderEditorViewController () <TGFolderEditorListHandler>

@property (nonatomic, strong) TGFolderEditorListBridge *list;

@end

@implementation TGFolderEditorViewController

- (instancetype)initWithFolderId:(NSInteger)folderId {
	TGFolderEditorListBridge *list = [[TGFolderEditorListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	_folderId = folderId;
	_inviteLinks = [NSMutableArray array];
	return self;
}

#pragma mark - lifecycle

- (void)viewDidLoad {
	[self buildStatusLabel];
	[super viewDidLoad];
}

- (void)viewWillLayoutSubviews {
	[super viewWillLayoutSubviews];
	[self layoutStatusLabel];
}

#pragma mark - the screen

- (NSString *)screenTitle {
	return self.folderId ? TGStr_ChatListFolder_TitleEdit() : TGStr_ChatListFolder_TitleCreate();
}

- (BOOL)canSave {
	return self.draftLoaded && !self.savingDraft && [self trimmedTitle].length > 0;
}

- (void)saveDraft {
	[self commitDraft];
}

- (BOOL)showsFolderSections {
	return self.draftLoaded && self.folderId != 0;
}

#pragma mark - loading

- (void)loadModelsWithCompletion:(void (^)(TGFolderEditorModels *container, NSError *error))completion {
	[self loadDraft];
	[self loadChosenChatLimit];
	if (self.folderId)
		[self loadInviteLinks];
	else
		[self loadFolderLimit];
	if (completion) {
		TGFolderEditorModels *container = [[TGFolderEditorModels alloc] init];
		NSDictionary *models = [self modelsByList];
		container.detailRows = models[@"detailRows"];
		container.includeRows = models[@"includeRows"];
		container.excludeRows = models[@"excludeRows"];
		container.inviteRows = models[@"inviteRows"];
		container.deleteRows = models[@"deleteRows"];
		completion(container, nil);
	}
}

- (NSDictionary *)modelsByList {
	return @{
		@"detailRows": [self detailModels],
		@"includeRows": [self sectionModelsIncluding:YES],
		@"excludeRows": [self sectionModelsIncluding:NO],
		@"inviteRows": [self inviteModels],
		@"deleteRows": [self deleteModels]
	};
}

- (void)refreshScreen {
	self.list.detailRowsModels = [self detailModels];
	self.list.includeRowsModels = [self sectionModelsIncluding:YES];
	self.list.excludeRowsModels = [self sectionModelsIncluding:NO];
	self.list.inviteRowsModels = [self inviteModels];
	self.list.deleteRowsModels = [self deleteModels];
	[super refreshScreen];
}

#pragma mark - list models

- (NSMutableDictionary *)modelWithIdentifier:(NSString *)identifier title:(NSString *)title detail:(NSString *)detail {
	NSMutableDictionary *model = [NSMutableDictionary dictionaryWithDictionary:@{
		@"identifier": identifier,
		@"title": title ?: @""
	}];
	if (detail)
		model[@"detail"] = detail;
	return model;
}

- (NSArray *)detailModels {
	if (!self.draftLoaded)
		return @[];
	NSMutableDictionary *name = [NSMutableDictionary dictionaryWithDictionary:@{
		@"identifier": @"details.name",
		@"title": self.draft.name.text.text ?: @"",
		@"isName": @YES
	}];
	NSString *placeholder = TGStr_ChatListFolder_NamePlaceholder();
	if (placeholder)
		name[@"placeholder"] = placeholder;
	NSMutableArray *rows = [NSMutableArray arrayWithObject:name];
	[rows addObject:@{@"identifier": @"details.icon", @"title": TGStr_Folders_Icon(), @"detail": [self iconDetail], @"isIcon": @YES}];
	NSMutableArray *colours = [NSMutableArray array];
	for (NSUInteger index = 0; index < 7; index++)
		[colours addObject:@(kFolderTagColours[index])];
	[rows addObject:@{@"identifier": @"details.colour", @"colourId": @([self draftColourId]), @"colours": colours, @"isColour": @YES}];
	return rows;
}

- (NSArray *)sectionModelsIncluding:(BOOL)included {
	if (!self.draftLoaded)
		return @[];
	NSString *prefix = included ? @"include" : @"exclude";
	TGChatFolderChatIdsKey key = included ? TGChatFolderChatIdsIncluded : TGChatFolderChatIdsExcluded;
	NSArray *flags = included ? [self includeKeys] : [self excludeKeys];
	NSArray *titles = included ? [self includeTitles] : [self excludeTitles];
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger index = 0; index < flags.count; index++) {
		TGChatFolderFlagKey flag = [flags[index] integerValue];
		[rows addObject:@{
			@"identifier": [NSString stringWithFormat:@"%@.%ld", prefix, (long)flag],
			@"title": titles[index],
			@"value": @(TGChatFolderFlag(self.draft, flag)),
			@"isSwitch": @YES,
			@"flag": @(flag)
		}];
	}
	for (NSNumber *chatId in TGChatFolderChatIds(self.draft, key)) {
		[rows addObject:[self modelWithIdentifier:[NSString stringWithFormat:@"%@.chat.%@", prefix, chatId]
										   title:[self titleForChatId:chatId]
										  detail:nil]];
		NSMutableDictionary *last = [rows.lastObject mutableCopy];
		last[@"chatId"] = chatId;
		last[@"removable"] = @YES;
		last[@"key"] = @(key);
		rows[rows.count - 1] = last;
	}
	[rows addObject:@{
		@"identifier": [NSString stringWithFormat:@"%@.add", prefix],
		@"title": included ? TGStr_ChatList_AddChatsToFolder() : TGStr_ChatListFolder_ExcludeChatsTitle(),
		@"enabled": @YES,
		@"key": @(key)
	}];
	return rows;
}

- (NSArray *)inviteModels {
	if (!self.draftLoaded)
		return @[];
	NSMutableArray *rows = [NSMutableArray array];
	for (TDChatFolderInviteLink *link in self.inviteLinks) {
		NSString *url = link.inviteLink ?: @"";
		NSInteger count = (NSInteger)link.chatIds.count;
		NSMutableDictionary *model = [self modelWithIdentifier:[NSString stringWithFormat:@"link.%@", url]
														 title:link.name.length ? link.name : url
														detail:TGStr_FolderLinkPreview_TextAddChatsCount(count)];
		model[@"removable"] = @YES;
		model[@"linkUrl"] = url;
		[rows addObject:model];
	}
	[rows addObject:@{
		@"identifier": @"link.new",
		@"title": TGStr_ChatListFilter_CreateLinkNew(),
		@"enabled": @(![self draftHasExcludeOrFilterSet])
	}];
	return rows;
}

- (NSArray *)deleteModels {
	return @[ [self modelWithIdentifier:@"delete" title:TGStr_ChatList_AlertDeleteFolderTitle() detail:nil] ];
}

#pragma mark - status label

- (void)buildStatusLabel {
	self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	self.statusLabel.backgroundColor = [UIColor clearColor];
	self.statusLabel.textAlignment = NSTextAlignmentCenter;
	self.statusLabel.font = [UIFont systemFontOfSize:15];
	self.statusLabel.numberOfLines = 3;
	self.statusLabel.textColor = [[TGTheme shared] secondaryTextColour];
	self.statusLabel.userInteractionEnabled = NO;
	self.statusLabel.hidden = YES;
	[self.tableView addSubview:self.statusLabel];
}

- (void)layoutStatusLabel {
	if (!self.statusLabel || self.statusLabel.hidden)
		return;
	CGRect bounds = self.tableView.bounds;
	self.statusLabel.frame = CGRectMake(20,
		floor((bounds.size.height - 60) / 2), bounds.size.width - 40, 60);
	[self.tableView bringSubviewToFront:self.statusLabel];
}

- (void)showStatus:(NSString *)text {
	if (!text.length) {
		self.statusLabel.hidden = YES;
		return;
	}
	self.statusLabel.text = text;
	self.statusLabel.textColor = [[TGTheme shared] secondaryTextColour];
	self.statusLabel.hidden = NO;
	[self layoutStatusLabel];
}

- (CGRect)rectForStableIdentifier:(NSString *)identifier {
	NSInteger section = 0;
	for (TGTableSection *candidate in self.screen.sections) {
		NSInteger row = 0;
		for (TGTableRow *item in candidate.rows) {
			if ([item.identifier hasSuffix:identifier])
				return [self.tableView rectForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:section]];
			row++;
		}
		section++;
	}
	return CGRectZero;
}

#pragma mark - list selection

- (void)selectDetailRowsModel:(NSDictionary *)model {
	if ([[model objectForKey:@"identifier"] isEqualToString:@"details.icon"])
		[self pushIconPicker];
}

- (void)selectIncludeRowsModel:(NSDictionary *)model {
	if ([[model objectForKey:@"identifier"] hasSuffix:@".add"])
		[self addChatsToKey:(TGChatFolderChatIdsKey)[[model objectForKey:@"key"] integerValue] included:YES];
}

- (void)selectExcludeRowsModel:(NSDictionary *)model {
	if ([[model objectForKey:@"identifier"] hasSuffix:@".add"])
		[self addChatsToKey:(TGChatFolderChatIdsKey)[[model objectForKey:@"key"] integerValue] included:NO];
}

- (void)selectInviteRowsModel:(NSDictionary *)model {
	NSString *identifier = [model objectForKey:@"identifier"];
	if ([identifier isEqualToString:@"link.new"]) {
		[self createInviteLink];
		return;
	}
	NSString *url = [model objectForKey:@"linkUrl"];
	for (TDChatFolderInviteLink *link in self.inviteLinks)
		if ([link.inviteLink isEqualToString:url]) {
			[self openLinkActionsForLink:link];
			return;
		}
}

- (void)selectDeleteRowsModel:(NSDictionary *)model {
	[self confirmDeleteFolder];
}

- (void)removeIncludeRowsModel:(NSDictionary *)model {
	NSNumber *chatId = [model objectForKey:@"chatId"];
	if (chatId)
		[self removeChatId:chatId fromKey:(TGChatFolderChatIdsKey)[[model objectForKey:@"key"] integerValue]];
}

- (void)removeExcludeRowsModel:(NSDictionary *)model {
	NSNumber *chatId = [model objectForKey:@"chatId"];
	if (chatId)
		[self removeChatId:chatId fromKey:(TGChatFolderChatIdsKey)[[model objectForKey:@"key"] integerValue]];
}

- (void)removeInviteRowsModel:(NSDictionary *)model {
	NSString *url = [model objectForKey:@"linkUrl"];
	for (TDChatFolderInviteLink *link in self.inviteLinks)
		if ([link.inviteLink isEqualToString:url]) {
			[self deleteLink:link];
			return;
		}
}

- (void)setIncludeRowsModel:(NSDictionary *)model on:(BOOL)on {
	NSNumber *flag = [model objectForKey:@"flag"];
	if (flag)
		[self setFlag:(TGChatFolderFlagKey)flag.integerValue on:on];
}

- (void)setExcludeRowsModel:(NSDictionary *)model on:(BOOL)on {
	NSNumber *flag = [model objectForKey:@"flag"];
	if (flag)
		[self setFlag:(TGChatFolderFlagKey)flag.integerValue on:on];
}

- (void)changeItem:(id<TGFolderEditorItem>)item value:(NSInteger)value {
	NSDictionary *model = ((TGFolderEditorListItem *)item).model;
	if ([[model objectForKey:@"identifier"] isEqualToString:@"details.colour"])
		[self selectColourId:value];
}

- (void)changeDeleteRowsModel:(NSDictionary *)model value:(NSInteger)value {
}

- (void)changeDetailRowsModel:(NSDictionary *)model value:(NSInteger)value {
	if ([[model objectForKey:@"identifier"] isEqualToString:@"details.colour"])
		[self selectColourId:value];
}

- (void)changeExcludeRowsModel:(NSDictionary *)model value:(NSInteger)value {
}

- (void)changeIncludeRowsModel:(NSDictionary *)model value:(NSInteger)value {
}

- (void)changeInviteRowsModel:(NSDictionary *)model value:(NSInteger)value {
}

- (void)setDeleteRowsModel:(NSDictionary *)model on:(BOOL)on {
}

- (void)setDetailRowsModel:(NSDictionary *)model on:(BOOL)on {
}

- (void)setInviteRowsModel:(NSDictionary *)model on:(BOOL)on {
}

- (void)removeDeleteRowsModel:(NSDictionary *)model {
}

- (void)removeDetailRowsModel:(NSDictionary *)model {
}

@end
