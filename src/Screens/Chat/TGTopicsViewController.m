#import "TGTopicsViewControllerInternal.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGTopicsScreen.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+Forums.h"
#import "TGCustomEmojiCache.h"
#import "TGHexColour.h"

@interface TGTopicsViewController () <TGTopicsScreenSource>

@end

@implementation TGTopicsViewController

- (instancetype)init {
	__block __weak TGTopicsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGTopicsScreenBuild(source); } style:TGTopicsScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_topics = @[];
	_pinnedRowList = @[];
	_topicRowList = @[];
	_canCreateTopics = YES;
	_canManageTopics = YES;
	_canDeleteTopics = YES;
	return self;
}

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
	if (self.themeChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.themeChangedObserverToken];
	if (self.customEmojiObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.customEmojiObserverToken];
	if (self.forumTopicObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.forumTopicObserverToken];
}

- (void)didReceiveMemoryWarning {
	[super didReceiveMemoryWarning];
	TGTopicFlushAvatarCache();
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	[self buildTitleView];
	[self buildBackgroundView];
	[self loadRights];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] forumTopicDefaultIconsWithCompletion:^(NSArray *icons, TDError *error) {
		if (error) {
			[weakSelf showError:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			return;
		}
		weakSelf.iconChoices = icons;
	}];

	self.themeChangedObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGThemeChangedNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf themeChanged];
				}];

	self.customEmojiObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGCustomEmojiImagesDidChangeNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf customEmojiChanged];
				}];

	self.forumTopicObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGForumTopicDidChangeNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf forumTopicChanged:note];
				}];

	[self loadFirstPage];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	if (self.loadedOnce)
		[self loadFirstPage];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	if (self.emptyContainer && !self.emptyContainer.hidden)
		[self layoutEmptyContent];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	UIActionSheet *actionSheet = self.currentActionSheet;
	[actionSheet dismissWithClickedButtonIndex:actionSheet.cancelButtonIndex
									  animated:NO];
	self.currentActionSheet = nil;
	[TGPopupMenu dismiss];
}

#pragma mark - the screen

- (NSString *)screenTitle {
	return self.chatTitle.length ? self.chatTitle : TGStr_ChatList_Search_FilterTopics();
}

- (BOOL)showsPinnedSection {
	return self.searchResults == nil && self.pinnedRowList.count > 0;
}

- (NSArray *)pinnedRows {
	return self.pinnedRowList;
}

- (NSArray *)topicRows {
	return self.topicRowList;
}

- (BOOL)hasMoreTopics {
	return self.searchResults == nil && !self.reachedEnd;
}

- (void)loadMoreTopics {
	[self loadNextPage];
}

- (void)moveFrom:(NSInteger)from to:(NSInteger)to {
	[self moveTopicFromRow:from toRow:to];
}

- (void)searchChanged:(NSString *)text {
	[self searchTextChanged:text];
}

- (void)searchSubmitted {
	[self runSearchNow];
}

- (void)reloadTopics {
	[self loadFirstPage];
}

- (BOOL)showsNewTopicButton {
	return self.canCreateTopics && !self.reordering;
}

- (BOOL)isReordering {
	return self.reordering;
}

- (void)newTopicPressed {
	[self beginCreatingTopic];
}

- (void)finishReordering {
	[self endReordering];
}

#pragma mark - chrome

- (void)buildBackgroundView {
	UIView *background = [[UIView alloc] initWithFrame:self.tableView.bounds];
	background.backgroundColor = [[TGTheme shared] listBackgroundColour];
	background.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

	UIColor *ink = TGColourFromHex(0x8b97a5);

	self.emptyContainer = [[TGPlaceholderView alloc] initWithFrame:CGRectMake(0, 0, 250, 0)];
	self.emptyContainer.userInteractionEnabled = NO;
	self.emptyContainer.hidden = YES;
	[background addSubview:self.emptyContainer];

	self.emptyContainer.iconView.image = [UIImage imageNamed:@"NoMessages.png"];

	self.emptyContainer.titleLabel.font = [UIFont boldSystemFontOfSize:15];
	self.emptyContainer.titleLabel.textColor = ink;
	self.emptyContainer.titleLabel.text = TGStr_ChatList_EmptyTopicsTitle();

	self.emptyContainer.bodyLabel.font = [UIFont systemFontOfSize:14];
	self.emptyContainer.bodyLabel.textColor = ink;
	self.emptyContainer.bodyLabel.text = TGStr_ChatList_EmptyTopicsText();

	self.spinner = [[UIActivityIndicatorView alloc]
		initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
	self.spinner.center = CGPointMake(background.bounds.size.width / 2.0f, 120);
	self.spinner.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
	self.spinner.hidesWhenStopped = YES;
	[background addSubview:self.spinner];

	self.tableView.backgroundView = background;
}

- (void)buildTitleView {
	TGTheme *theme = [TGTheme shared];
	UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 200, 44)];
	header.clipsToBounds = NO;

	UILabel *name = [[TGEmojiLabel alloc] initWithFrame:CGRectMake(0, -2, 200, 19)];
	name.text = self.chatTitle.length ? self.chatTitle : TGStr_ChatList_Search_FilterTopics();
	name.font = [UIFont boldSystemFontOfSize:16];
	name.textColor = [theme barTitleColour];
	name.backgroundColor = [UIColor clearColor];
	name.textAlignment = NSTextAlignmentCenter;
	name.lineBreakMode = NSLineBreakByTruncatingTail;
	name.shadowColor = TGColourFromHex(0x3d5c81);
	name.shadowOffset = CGSizeMake(0, -1);
	[header addSubview:name];

	self.subtitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 26, 200, 15)];
	self.subtitleLabel.font = [UIFont boldSystemFontOfSize:12];
	self.subtitleLabel.textColor = TGColourFromHex(0xe0eefd);
	self.subtitleLabel.shadowColor = TGColourFromHex(0x3d5c81);
	self.subtitleLabel.shadowOffset = CGSizeMake(0, -1);
	self.subtitleLabel.backgroundColor = [UIColor clearColor];
	self.subtitleLabel.textAlignment = NSTextAlignmentCenter;
	[header addSubview:self.subtitleLabel];

	self.navigationItem.titleView = header;
}

- (void)updateSubtitle {
	NSInteger count = MAX(self.totalCount, (NSInteger)self.topics.count);
	if (count <= 0)
		self.subtitleLabel.text = @"";
	else if (count == 1)
		self.subtitleLabel.text = TGStr_Topics_1Topic();
	else
		self.subtitleLabel.text = TGStr_Topics_LdTopics((long)count);
}

- (void)updateEmptyState {
	if (!self.emptyContainer)
		return;

	BOOL empty;
	NSString *title;
	NSString *text;

	if (self.searchResults) {
		empty = (self.searchResults.count == 0);
		title = TGStr_ChatList_Search_NoResults();
		text = TGStr_ChatList_Search_NoResultsDescription();
	} else {
		empty = (self.topics.count == 0 && self.loadedOnce);
		title = TGStr_ChatList_EmptyTopicsTitle();
		text = TGStr_ChatList_EmptyTopicsText();
	}

	self.emptyContainer.hidden = !empty;
	if (!empty)
		return;

	self.emptyContainer.titleLabel.text = title;
	self.emptyContainer.bodyLabel.text = text;
	[self layoutEmptyContent];
}

- (void)layoutEmptyContent {
	CGFloat width = 250;
	CGFloat height = [self.emptyContainer layoutContentWidth:width];

	UIView *background = self.tableView.backgroundView;
	CGRect bounds = background ? background.bounds : self.tableView.bounds;
	self.emptyContainer.frame = CGRectMake((int)((bounds.size.width - width) / 2),
		(int)((bounds.size.height - height) / 2), width, height);
}

- (void)themeChanged {
	TGTheme *theme = [TGTheme shared];
	TGTopicFlushAvatarCache();
	[theme styleNavigationBar:self.navigationController.navigationBar];
	self.tableView.backgroundColor = [theme listBackgroundColour];
	self.tableView.backgroundView.backgroundColor = [theme listBackgroundColour];
	[self buildTitleView];
	[self updateSubtitle];
	[self updateEmptyState];
	[self.tableView reloadData];
}

- (void)customEmojiChanged {
	[self rebuildTopicRows];
	[self refreshScreen];
}

- (void)forumTopicChanged:(NSNotification *)note {
	int64_t chatId = [note.userInfo[TGForumTopicChatIdKey] longLongValue];
	if (chatId != self.chatId)
		return;
	[self loadFirstPage];
}

@end
