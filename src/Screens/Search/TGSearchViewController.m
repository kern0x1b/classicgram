#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatStore.h"
#import "TDError.h"
#import "TGClient+Contacts.h"
#import "TGClient+ChatState.h"
#import "AppDelegate.h"
#import "TGImageDecode.h"
#import "TGSearchViewController.h"
#import "TGSearchViewControllerInternal.h"
#import "TGGroupMemberRow.h"
#import "TGSearchListBridge.h"
#import "TGSearchModels.h"
#import "TGSearchRowModel.h"
#import "TGSearchChromeDelegate.h"
#import "TGStrings.h"
#import "TGClient+Search.h"
#import "TGClient+ChatList.h"
#import "TGClient+WebLinks.h"
#import "TGSearchCalendarViewController.h"
#import "TGSavedMessagesText.h"
#import "TGContactsService.h"
#import "TGProfileService.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"
#import "TGWebLinkService.h"
#import "TGChatSummary.h"
#import "TGSnackbar.h"

NSString *const kSearchRecentsKey = @"TGSearchRecentPeers";
const NSUInteger kSearchRecentsLimit = 12;

const NSInteger kSheetRowActions = 0;

@interface TGSearchViewController () <UIActionSheetDelegate, TGSearchListHandler, TGSearchChromeDelegate>
@end

@implementation TGSearchViewController

@dynamic contacts;

- (NSArray *)contacts {
	return _contacts;
}

+ (NSArray *)chatTypeTitles {
	return @[ TGStr_HashtagSearch_AllChats(),
		TGStr_ChatSettings_PrivateChats(),
		TGStr_ChatSettings_Groups(),
		TGStr_AutoDownloadSettings_Channels() ];
}

+ (TDSearchMessagesChatTypeFilter *)chatTypeForIndex:(NSInteger)index {
	switch (index) {
		case 0:
			return nil;
		case 1:
			return [[TDSearchMessagesChatTypeFilterPrivate alloc] init];
		case 2:
			return [[TDSearchMessagesChatTypeFilterGroup alloc] init];
		case 3:
			return [[TDSearchMessagesChatTypeFilterChannel alloc] init];
		default:
			return nil;
	}
	return nil;
}

+ (NSArray *)scopeTitles {
	return @[ TGStr_ChatList_Tabs_All(),
		TGStr_PeerInfo_PaneMedia(),
		TGStr_PeerInfo_PaneLinks(),
		TGStr_PeerInfo_PaneFiles(),
		TGStr_Cache_Music(),
		TGStr_PeerInfo_PaneVoiceAndVideo() ];
}

+ (TDSearchMessagesFilter *)filterForScope:(NSInteger)scope {
	switch (scope) {
		case 0:
			return nil;
		case 1:
			return [[TDSearchMessagesFilterPhotoAndVideo alloc] init];
		case 2:
			return [[TDSearchMessagesFilterUrl alloc] init];
		case 3:
			return [[TDSearchMessagesFilterDocument alloc] init];
		case 4:
			return [[TDSearchMessagesFilterAudio alloc] init];
		case 5:
			return [[TDSearchMessagesFilterVoiceAndVideoNote alloc] init];
		default:
			return nil;
	}
	return nil;
}

+ (BOOL)isTagQuery:(NSString *)query {
	return query.length > 1 &&
		([query hasPrefix:@"#"] || [query hasPrefix:@"$"]);
}

- (instancetype)init {
	TGSearchListBridge *list = [[TGSearchListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;

	_list = list;
	list.handler = self;

	self.chatHits = @[];
	self.contactHits = @[];
	self.globalHits = @[];
	self.messageHits = @[];
	self.contacts = @[];
	self.sections = @[];
	self.hashtagHits = @[];
	self.recentTags = @[];
	self.remoteRecents = @[];
	self.topPeers = @[];
	self.tmeLinks = @[];
	self.senderCandidates = @[];
	self.liveLocations = @[];
	self.recentMatches = @[];
	_query = @"";
	_scope = 0;
	_messagesOffset = @"";
	_messagesFromId = 0;
	self.avatars = [NSMutableDictionary dictionary];
	self.avatarsRequested = [NSMutableSet set];
	[self loadRecents];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	self.navigationItem.hidesBackButton = YES;
	[self installFilterObservers];

	__weak typeof(self) weakSelf = self;
	[TGContactsService contactsWithCompletion:^(NSArray *users, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.contacts = users;
		[strongSelf runLocalSearch];
	}];

	[TGChatService recentlyFoundChatsWithQuery:@"" limit:12 completion:^(NSArray<TGChatSummary *> *chats, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.remoteRecents = error ? @[] : chats;
		if (![strongSelf hasActiveQuery])
			[strongSelf rebuildSections];
	}];

	[TGChatService topChatsWithCompletion:^(NSArray *chats, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		strongSelf.topPeers = [strongSelf peerRowsFromChats:chats];
		if (![strongSelf hasActiveQuery])
			[strongSelf rebuildSections];
	}];

	[TGWebLinkService recentlyVisitedTMeUrlsWithReferrer:@"" completion:^(NSArray<TDTMeUrl *> *urls, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.tmeLinks = [strongSelf linkRowsFromUrls:urls];
		if (![strongSelf hasActiveQuery])
			[strongSelf rebuildSections];
	}];

	[self reloadRecentTags];

	[self rebuildSections];
	if (self.presetQuery.length) {
		[self setSearchText:self.presetQuery];
		[self searchTextChanged:self.presetQuery];
	}
}

- (void)viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
	if (!self.presetQuery.length && !_didFocusInitialSearch) {
		_didFocusInitialSearch = YES;
		[self focusSearchField];
	}
}

#pragma mark - bridge

- (void)loadModelsWithCompletion:(void (^)(TGSearchModels *container, NSError *error))completion {
	TGSearchModels *container = [[TGSearchModels alloc] init];
	container.rows = [self buildRowModels];
	container.tags = [self buildTagModels];
	completion(container, nil);
}

- (BOOL)isSelectedRowsModel:(TGSearchRowModel *)model {
	return NO;
}

- (NSArray *)scopeSegments {
	return _scopedChatId ? @[] : [[self class] scopeTitles];
}

- (NSInteger)scopeIndex {
	return _scope;
}

- (void)selectScope:(NSInteger)index {
	if (index == _scope)
		return;
	_scope = index;
	[self restartSearch];
}

- (NSString *)searchPlaceholder {
	if (_scopedChatId)
		return [TGStr_Search_SearchInPrefix() stringByAppendingString:(_scopedChatTitle ?: TGStr_ChatList_UnnamedChat())];
	return TGStr_Common_Search();
}

- (void)searchTextChanged:(NSString *)query {
	[self applySearchQuery:query];
}

- (NSString *)searchStatusText {
	if (self.sections.count)
		return @"";
	if (![self hasActiveQuery]) {
		return _scopedChatId
			? [TGStr_Search_SearchInPrefix() stringByAppendingString:(_scopedChatTitle ?: TGStr_HashtagSearch_ThisChat())]
			: TGStr_DialogList_SearchLabel();
	}
	return (_pending > 0 || _debouncing)
		? TGStr_Channel_Stickers_Searching()
		: TGStr_Conversation_SearchNoResults();
}

- (BOOL)hasMore {
	return self.messageHits.count > 0 && (self.hasActiveQuery) &&
		(_messagesOffset.length > 0 || (_scopedChatId && _messagesFromId != 0));
}

- (BOOL)filterVisible {
	return YES;
}

- (NSInteger)filterHeight {
	BOOL scoped = _scopedChatId != 0;
	CGFloat height = scoped ? kSearchScopeHeight : kSearchTagStripHeight;
	if (scoped && self.savedTags.count)
		height += kSearchTagStripHeight;
	return (NSInteger)height;
}

- (BOOL)chatTypesVisible {
	return _scopedChatId == 0;
}

- (NSArray *)chatTitles {
	return [[self class] chatTypeTitles];
}

- (NSInteger)chatTypeIndex {
	return _chatTypeIndex;
}

- (NSString *)scopeTitle {
	return [_scopedChatTitle length]
		? [TGStr_Search_ScopeChatPrefix() stringByAppendingString:_scopedChatTitle]
		: @"";
}

- (NSString *)senderTitle {
	return _senderUserId
		? [TGStr_Conversation_SearchByName_Prefix() stringByAppendingString:(_senderName ?: @"")]
		: TGStr_Search_SenderAnyoneButton();
}

- (BOOL)isScoped {
	return _scopedChatId != 0;
}

- (BOOL)showSender {
	return _scopedChatId != 0 && _scopedIsGroup;
}

- (BOOL)senderSelected {
	return _senderUserId != 0;
}

- (BOOL)hasTags {
	return self.savedTags.count != 0;
}

- (NSString *)sheetTitle {
	return TGStr_Search_SenderSheetTitle();
}

- (void)senderTapped {
	[self.view endEditing:YES];
}

- (void)applySender:(NSInteger)value {
	if (value == 0) {
		[self applySender:0 name:nil];
		return;
	}
	NSUInteger candidateIndex = (NSUInteger)(value - 1);
	if (candidateIndex >= self.senderCandidates.count)
		return;
	TGGroupMemberRow *person = self.senderCandidates[candidateIndex];
	[self applySender:person.identifier name:person.name];
	[self focusSearchField];
}

- (void)cancel {
	[self.view endEditing:YES];
	[self.navigationController popViewControllerAnimated:YES];
}

- (void)loadMore {
	[self loadMoreIfPossible];
}

- (void)searchCategoryHeaderDidTapClear:(NSString *)title {
	if ([title isEqualToString:TGStr_DialogList_SearchSectionRecent()])
		[self clearRecents];
	else if ([title isEqualToString:TGStr_Search_RecentHashtags()])
		[self clearRecentTags];
}

#pragma mark - modes

- (BOOL)hasActiveQuery {
	return _query.length != 0 || _tagEmoji.length != 0 || _tagCustomEmojiId != 0 ||
		_senderUserId != 0 || _dateAnchored || [self scopeRunsWithoutQuery];
}

- (BOOL)scopeRunsWithoutQuery {
	if (_scopedChatId)
		return NO;
	return _scope != 0;
}

- (NSArray *)peerRowsFromChats:(NSArray *)chats {
	NSMutableArray *rows = [NSMutableArray array];
	for (TDChat *chat in chats) {
		int64_t chatId = chat.identifier;
		NSString *title = chat.title;
		if (!chatId || !title.length)
			continue;
		[rows addObject:@{@"title" : title,
			@"chatId" : @(chatId),
			@"isGroup" : @(TGChatIsGroup(chat)),
			@"isTopPeer" : @YES,
			@"fileId" : (TGChatPhotoFileId(chat, [TGSettingsService savedMessagesChatId])
					?: [TGProfileService photoFileIdForChat:chatId]
					?
					: [NSNull null])}];
		if (rows.count >= 10)
			break;
	}
	return rows;
}

- (NSString *)usernameFromTMeUrl:(NSString *)url {
	if (!url.length)
		return nil;
	NSRange marker = [url rangeOfString:@"t.me/" options:NSBackwardsSearch];
	if (marker.location == NSNotFound)
		return nil;
	NSString *tail = [url substringFromIndex:marker.location + marker.length];
	NSRange slash = [tail rangeOfString:@"/"];
	if (slash.location != NSNotFound)
		tail = [tail substringToIndex:slash.location];
	NSRange question = [tail rangeOfString:@"?"];
	if (question.location != NSNotFound)
		tail = [tail substringToIndex:question.location];
	if ([tail hasPrefix:@"+"] || [tail hasPrefix:@"joinchat"])
		return nil;
	return tail.length ? tail : nil;
}

- (NSArray *)linkRowsFromUrls:(NSArray<TDTMeUrl *> *)urls {
	NSMutableArray *rows = [NSMutableArray array];
	NSMutableSet *seen = [NSMutableSet set];
	for (TDTMeUrl *entry in urls) {
		NSString *url = entry.url;
		if (!url.length || [seen containsObject:url])
			continue;
		TDTMeUrlType *type = entry.type;
		if (type.kind == TDTMeUrlTypeKindTMeUrlTypeStickerSet)
			continue;
		NSString *username = [self usernameFromTMeUrl:url];
		NSString *title = @"";
		NSInteger members = 0;
		int64_t userId = 0;
		int64_t chatId = 0;
		NSNumber *fileId = nil;
		if (type.kind == TDTMeUrlTypeKindTMeUrlTypeUser)
			userId = ((TDTMeUrlTypeUser *)type).userId;
		TDChatInviteLinkInfo *info = type.kind == TDTMeUrlTypeKindTMeUrlTypeChatInvite ? ((TDTMeUrlTypeChatInvite *)type).info : nil;
		if (info) {
			title = info.title;
			members = info.memberCount;
			chatId = info.chatId;
			if (info.photo.small)
				fileId = @(info.photo.small.identifier);
		}
		if (!title.length)
			title = username.length ? [@"@" stringByAppendingString:username] : url;

		NSString *subtitle = @"";
		if (members > 0)
			subtitle = TGStr_Conversation_StatusMembers(members);
		else if (username.length && ![title isEqualToString:[@"@" stringByAppendingString:username]])
			subtitle = [@"@" stringByAppendingString:username];

		BOOL isGroup = type.kind == TDTMeUrlTypeKindTMeUrlTypeSupergroup || type.kind == TDTMeUrlTypeKindTMeUrlTypeChatInvite;
		[seen addObject:url];
		[rows addObject:@{@"title" : title,
			@"subtitle" : subtitle,
			@"tmeUrl" : url,
			@"username" : (username ?: @""),
			@"userId" : @(userId),
			@"chatId" : @(chatId),
			@"isGroup" : @(isGroup),
			@"fileId" : (fileId ?: [NSNull null])}];
		if (rows.count >= 6)
			break;
	}
	return rows;
}

- (void)reloadRecentTags {
	__weak typeof(self) weakSelf = self;
	[TGMessageService searchedForTagsWithPrefix:@"" limit:12 completion:^(NSArray<NSString *> *tags, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.recentTags = error ? @[] : tags;
		if (![strongSelf hasActiveQuery])
			[strongSelf rebuildSections];
	}];
}

@end
