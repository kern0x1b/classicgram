#import "TDError.h"
#import "TGStoryService.h"
#import "TGStoryViewersViewController.h"
#import "TGStoryViewersListBridge.h"
#import "TGStoryViewersModels.h"
#import "TGStoryViewersFooter.h"
#import "TGStoryHelpers.h"
#import "TGActionSheet.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfileViewController.h"
#import "TGContactsService.h"
#import "TGSettingsService.h"

@interface TGStoryViewersViewController () <TGStoryViewersListHandler>
@property (nonatomic, strong) TGStoryViewersListBridge *list;
@property (nonatomic, copy) NSString *nextOffset;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL exhausted;
@property (nonatomic, assign) NSInteger loadGeneration;
@property (nonatomic, assign) TGStoryViewerSortMode sortMode;
@end

@implementation TGStoryViewersViewController

- (instancetype)init {
	TGStoryViewersListBridge *list = [[TGStoryViewersListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (BOOL)isChannelInteractions {
	return self.chatId != 0 && [TGSettingsService me] != nil &&
		self.chatId != TGStoryChatId([TGSettingsService me], @"id");
}

- (NSString *)footerText {
	return TGStoryViewersFooterText(self.list.loaded, self.list.loadFailed, self.list.models.count);
}

- (BOOL)canLoadMore {
	return !self.exhausted && !self.list.loadFailed;
}

- (BOOL)showsRetry {
	return self.list.loadFailed;
}

- (void)loadModelsWithCompletion:(void (^)(TGStoryViewersModels *container, NSError *error))completion {
	self.sortMode = [self isChannelInteractions] ? TGStoryViewerSortRecent : TGStoryViewerSortReactions;
	self.nextOffset = nil;
	self.exhausted = NO;
	self.loading = YES;
	self.loadGeneration++;
	NSInteger generation = self.loadGeneration;
	__weak TGStoryViewersViewController *weakSelf = self;
	void (^handler)(NSArray *, NSString *, NSInteger, TDError *) =
			^(NSArray *page, NSString *nextOffset, NSInteger total, TDError *error) {
		(void)total;
		TGStoryViewersViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.loadGeneration != generation)
			return;
		strongSelf.loading = NO;
		if (error != nil) {
			completion(nil, [NSError errorWithDomain:@"TGStoryViewers" code:error.code userInfo:nil]);
			return;
		}
		strongSelf.nextOffset = nextOffset;
		strongSelf.exhausted = (nextOffset.length == 0);
		TGStoryViewersModels *container = [[TGStoryViewersModels alloc] init];
		container.models = page;
		completion(container, nil);
	};
	if ([self isChannelInteractions]) {
		[TGStoryService viewersOfStory:self.storyId
								   inChat:self.chatId
								 sortMode:self.sortMode
								   offset:nil
									limit:50
							   completion:handler];
	} else {
		[TGStoryService viewersOfStory:self.storyId
								 sortMode:self.sortMode
								   offset:nil
									limit:50
							   completion:handler];
	}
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
		if (!strongSelf || strongSelf.loadGeneration != generation)
			return;
		strongSelf.loading = NO;
		if (error != nil) {
			strongSelf.list.loaded = YES;
			strongSelf.list.loadFailed = YES;
			[strongSelf refreshScreen];
			return;
		}
		NSArray *existing = strongSelf.list.models ?: @[];
		strongSelf.list.models = [existing arrayByAddingObjectsFromArray:page];
		strongSelf.list.loaded = YES;
		strongSelf.nextOffset = nextOffset;
		strongSelf.exhausted = (nextOffset.length == 0);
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

- (void)retryLoad {
	self.list.loadFailed = NO;
	[self loadMore];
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
	self.nextOffset = nil;
	self.exhausted = NO;
	self.list.loaded = NO;
	self.list.loadFailed = NO;
	self.list.models = @[];
	[self refreshScreen];
	[self loadMore];
}

- (void)selectModel:(NSDictionary *)viewer {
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
