#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatStore.h"
#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TDError.h"
#import "TGClient+Contacts.h"
#import "TGClient+ChatState.h"
#import "AppDelegate.h"
#import "TGImageDecode.h"
#import "TGSearchViewController.h"
#import "TGSearchViewControllerInternal.h"
#import "TGSearchScreen.h"
#import "TGTableHostedViewData.h"
#import "TGTableSection.h"
#import "TGSearchCalendarViewController.h"
#import "TGClient+Search.h"
#import "TGClient+ChatList.h"
#import "TGClient+WebLinks.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import <QuartzCore/QuartzCore.h>
#import "UIView+SafeTint.h"

NSString *const kSearchRecentsKey = @"TGSearchRecentPeers";
const NSUInteger kSearchRecentsLimit = 12;

const NSInteger kSheetRowActions = 0;
const NSInteger kSheetSender = 4;

@interface TGSearchViewController () <TGSearchScreenSource>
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

+ (NSString *)chatTypeForIndex:(NSInteger)index {
	switch (index) {
		case 1:
			return @"private";
		case 2:
			return @"group";
		case 3:
			return @"channel";
		default:
			return nil;
	}
}

+ (NSArray *)scopeTitles {
	return @[ TGStr_ChatList_Tabs_All(),
		TGStr_PeerInfo_PaneMedia(),
		TGStr_PeerInfo_PaneLinks(),
		TGStr_PeerInfo_PaneFiles(),
		TGStr_Cache_Music(),
		TGStr_PeerInfo_PaneVoiceAndVideo() ];
}

+ (NSString *)filterForScope:(NSInteger)scope {
	switch (scope) {
		case 1:
			return @"searchMessagesFilterPhotoAndVideo";
		case 2:
			return @"searchMessagesFilterUrl";
		case 3:
			return @"searchMessagesFilterDocument";
		case 4:
			return @"searchMessagesFilterAudio";
		case 5:
			return @"searchMessagesFilterVoiceAndVideoNote";
		default:
			return nil;
	}
}

+ (BOOL)isTagQuery:(NSString *)query {
	return query.length > 1 &&
		([query hasPrefix:@"#"] || [query hasPrefix:@"$"]);
}

- (instancetype)init {
	__block __weak TGSearchViewController *source = nil;
	self = [super initWithBuilder:^{ return TGSearchScreenBuild(source); } style:TGSearchScreenStyle()];
	if (!self)
		return nil;
	source = self;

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

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] contactsWithCompletion:^(NSArray *users, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.contacts = users ?: @[];
		[strongSelf runLocalSearch];
	}];

	[[TGClient shared] recentlyFoundChatsWithQuery:@"" limit:12 completion:^(NSArray<TGChatSummary *> *chats, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.remoteRecents = error ? @[] : chats;
		if (![strongSelf hasActiveQuery])
			[strongSelf rebuildSections];
	}];

	[[TGClient shared] topChatsWithCompletion:^(NSArray *chats, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		strongSelf.topPeers = [strongSelf peerRowsFromChats:chats];
		if (![strongSelf hasActiveQuery])
			[strongSelf rebuildSections];
	}];

	[[TGClient shared] recentlyVisitedTMeUrlsWithReferrer:@"" completion:^(NSArray<TDTMeUrl *> *urls, TDError *error) {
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

- (NSArray *)searchSections {
	NSMutableArray *sections = [NSMutableArray array];
	CGFloat width = self.view.bounds.size.width;
	if (width < 1)
		width = [UIScreen mainScreen].applicationFrame.size.width;
	CGFloat filterHeight = [self layoutFilterBarWithWidth:width];
	if (filterHeight > 0) {
		TGTableHostedViewData *filter = [[TGTableHostedViewData alloc] init];
		filter.hostedView = self.filterBar;
		filter.height = filterHeight;
		TGTableSection *filterSection = [TGTableSection sectionWithIdentifier:@"search-filter" header:nil footer:nil];
		filterSection.headerSlotData = filter;
		filterSection.headerSlotHeight = filterHeight;
		[sections addObject:filterSection];
	}
	NSUInteger index = 0;
	for (NSDictionary *info in self.sections) {
		if ([info isKindOfClass:NSDictionary.class])
			[sections addObject:[self sectionForInfo:info index:index first:(index == 0)]];
		index++;
	}
	return sections;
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

- (void)cancel {
	[self.view endEditing:YES];
	[self.navigationController popViewControllerAnimated:YES];
}

- (void)reloadRecentTags {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] searchedForTagsWithPrefix:@"" limit:12 completion:^(NSArray<NSString *> *tags, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.recentTags = error ? @[] : tags;
		if (![strongSelf hasActiveQuery])
			[strongSelf rebuildSections];
	}];
}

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
			@"fileId" : (TGChatPhotoFileId(chat, [[TGClient shared] savedMessagesChatId])
					?: [[TGClient shared] photoFileIdForChat:chatId]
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
			title = info.title ?: @"";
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

@end
