#import "TDError.h"
#import "TGStoryService.h"
#import "TGStoryViewersViewController.h"
#import "TGStoryViewersScreen.h"
#import "TGClient+Stories.h"
#import "TGContactsService.h"
#import "TGStoryViewersFooter.h"
#import "TGStoryHelpers.h"
#import "TGActionSheet.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfileViewController.h"
#import "TGTableRow.h"
#import "TGSettingsService.h"

@interface TGStoryViewersViewController () <TGStoryViewersScreenSource>
@property (nonatomic, strong) NSMutableArray *viewers;
@property (nonatomic, copy) NSString *nextOffset;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL exhausted;
@property (nonatomic, assign) NSInteger loadGeneration;
@property (nonatomic, assign) TGStoryViewerSortMode sortMode;
@end

@implementation TGStoryViewersViewController

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
	self.viewers = [NSMutableArray array];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.sortMode = [self isChannelInteractions] ? TGStoryViewerSortRecent : TGStoryViewerSortReactions;
	[self loadMore];
}

- (BOOL)isChannelInteractions {
	return self.chatId != 0 && [TGSettingsService me] != nil &&
		self.chatId != TGStoryChatId([TGSettingsService me], @"id");
}

- (NSString *)footerText {
	return TGStoryViewersFooterText(self.loaded, self.loadFailed, self.viewers.count);
}

- (BOOL)canLoadMore {
	return !self.exhausted && !self.loadFailed;
}

- (NSArray *)viewerRows {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.viewers.count];
	__weak TGStoryViewersViewController *weakSelf = self;
	for (NSDictionary *viewer in self.viewers) {
		NSString *name = TGStoryString(viewer, @"name");
		NSString *emoji = TGStoryString(viewer, @"emoji");
		NSString *title = emoji.length > 0
			? [NSString stringWithFormat:@"%@  %@", name, emoji]
			: name;
		NSString *subtitle = TGStoryAgeText((int)TGStoryNumber(viewer, @"date"));
		NSString *identifier = [NSString stringWithFormat:@"viewer.%lu", (unsigned long)rows.count];
		[rows addObject:[TGTableRow subtitleRowWithIdentifier:identifier
														title:title
													 subtitle:subtitle
													   action:^{
														   [weakSelf openViewer:viewer];
													   }]];
	}
	if (self.loadFailed) {
		[rows addObject:[TGTableRow actionRowWithIdentifier:@"viewers.retry"
				title:TGStr_Common_Retry()
				enabled:YES
				action:^{
					[weakSelf retryLoad];
				}]];
	}
	return rows;
}

- (void)sortPressed {
	BOOL channel = [self isChannelInteractions];
	NSString *primaryTitle = channel
		? TGStr_Story_ViewList_ContextSortReposts()
		: TGStr_Story_ViewList_ContextSortReactions();
	TGStoryViewerSortMode primaryMode = channel ? TGStoryViewerSortReposts : TGStoryViewerSortReactions;
	NSString *recentTitle = TGStr_Story_ViewList_ContextSortRecent();
	NSString *infoTitle = channel
		? TGStr_Story_ViewList_ContextSortChannelInfo()
		: TGStr_Story_ViewList_ContextSortInfo();

	NSMutableArray *actions = [[NSMutableArray alloc] init];
	[actions addObject:[[TGActionSheetAction alloc]
			initWithTitle:self.sortMode == primaryMode ? [@"✓ " stringByAppendingString:primaryTitle] : primaryTitle
				   action:@"primary"]];
	[actions addObject:[[TGActionSheetAction alloc]
			initWithTitle:self.sortMode == TGStoryViewerSortRecent ? [@"✓ " stringByAppendingString:recentTitle] : recentTitle
				   action:@"recent"]];

	__weak TGStoryViewersViewController *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:infoTitle
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 (void)target;
						 TGStoryViewersViewController *strongSelf = weakSelf;
						 if (strongSelf == nil)
							 return;
						 TGStoryViewerSortMode newMode = [action isEqualToString:@"primary"]
							 ? primaryMode
							 : TGStoryViewerSortRecent;
						 [strongSelf applySortMode:newMode];
					 }
						  target:self];
	[sheet tg_showFromBarButtonItem:self.navigationItem.rightBarButtonItem inView:self.view];
}

- (void)applySortMode:(TGStoryViewerSortMode)mode {
	if (self.sortMode == mode)
		return;
	self.sortMode = mode;
	self.loadGeneration++;
	self.loading = NO;
	self.loaded = NO;
	self.loadFailed = NO;
	[self.viewers removeAllObjects];
	self.nextOffset = nil;
	self.exhausted = NO;
	[self refreshScreen];
	[self loadMore];
}

- (void)retryLoad {
	self.loadFailed = NO;
	[self loadMore];
}

- (void)loadMore {
	if (self.loading || self.exhausted)
		return;
	self.loading = YES;
	NSInteger generation = self.loadGeneration;
	__weak TGStoryViewersViewController *weakSelf = self;
	void (^handler)(NSArray *, NSString *, NSInteger, TDError *) =
			^(NSArray *page, NSString *nextOffset, NSInteger total, TDError *error) {
		(void)total;
		TGStoryViewersViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (strongSelf.loadGeneration != generation)
			return;
		strongSelf.loading = NO;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		if (error == nil) {
			[strongSelf.viewers addObjectsFromArray:page];
			strongSelf.nextOffset = nextOffset;
			strongSelf.exhausted = (nextOffset.length == 0);
		}
		[strongSelf refreshScreen];
	};

	if ([self isChannelInteractions]) {
		[TGStoryService viewersOfStory:self.storyId
								   inChat:self.chatId
								 sortMode:self.sortMode
								   offset:self.nextOffset
									limit:50
							   completion:handler];
	} else {
		[TGStoryService viewersOfStory:self.storyId
								 sortMode:self.sortMode
								   offset:self.nextOffset
									limit:50
							   completion:handler];
	}
}

- (void)openViewer:(NSDictionary *)viewer {
	int64_t actorId = TGStoryChatId(viewer, @"id");
	if (actorId == 0)
		return;
	NSString *name = TGStoryString(viewer, @"name");
	if (actorId < 0) {
		[TGProfileViewController showProfileForChatId:actorId
											   userId:0
												title:name
										 inNavigation:self.navigationController];
		return;
	}

	__weak TGStoryViewersViewController *weakSelf = self;
	[TGContactsService privateChatWithUser:actorId completion:^(int64_t chatId, TDError *error) {
		TGStoryViewersViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		[TGProfileViewController showProfileForChatId:chatId
											   userId:actorId
												title:name
										 inNavigation:strongSelf.navigationController];
	}];
}

@end
