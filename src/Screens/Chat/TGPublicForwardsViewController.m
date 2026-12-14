#import "TGPublicForwardsViewController.h"
#import "TGPublicForwardsListBridge.h"
<<<<<<< HEAD
#import "TGPublicForward.h"
=======
#import "TGPublicForwardsModels.h"
>>>>>>> 609beca2a1f4a5b08b2b4bd0bee7c98262b3b874
#import "TGClient+Channels.h"
#import "TGMessageService.h"
#import "TDError.h"

static const NSInteger kPublicForwardsPageSize = 50;

@interface TGPublicForwardsViewController () <TGPublicForwardsListHandler>
@property (nonatomic, strong) NSMutableArray<TGPublicForward *> *forwards;
@property (nonatomic, copy) NSString *nextOffset;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL failed;
@property (nonatomic, assign) NSInteger forwardsGeneration;
@property (nonatomic, strong) TGPublicForwardsListBridge *list;
@property (nonatomic, copy) void (^loadCompletion)(TGPublicForwardsModels *container, NSError *error);
@end

@implementation TGPublicForwardsViewController

- (instancetype)init {
	TGPublicForwardsListBridge *list = [[TGPublicForwardsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		self.forwards = [NSMutableArray array];
	}
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGPublicForwardsModels *container, NSError *error))completion {
	self.loadCompletion = completion;
	[self loadFirstPage];
}

- (void)refresh {
	[self loadFirstPage];
}

- (BOOL)isLoading {
	return self.loading;
}

- (BOOL)didFail {
	return self.failed;
}

- (BOOL)canLoadMore {
	return !self.loading && self.forwards.count > 0 && self.nextOffset.length > 0;
}

- (void)loadFirstPage {
	[self.forwards removeAllObjects];
	self.list.models = @[];
	self.nextOffset = nil;
	self.failed = NO;
	self.forwardsGeneration++;
	[self requestPageAtOffset:@""];
}

- (void)loadMoreForwards {
	if (![self canLoadMore])
		return;
	[self requestPageAtOffset:self.nextOffset];
}

- (void)requestPageAtOffset:(NSString *)offset {
	self.loading = YES;
	NSInteger generation = self.forwardsGeneration;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGMessageService publicForwardsOfMessage:self.messageId
										inChat:self.chatId
										offset:offset
										 limit:kPublicForwardsPageSize
									completion:^(NSArray<TGPublicForward *> *forwards, NSString *nextOffset, TDError *error) {
										TGPublicForwardsViewController *strongSelf = weakSelf;
										if (!strongSelf || strongSelf.forwardsGeneration != generation)
											return;
										strongSelf.loading = NO;
										if (error) {
											strongSelf.failed = YES;
										} else {
											[strongSelf.forwards addObjectsFromArray:forwards];
											strongSelf.nextOffset = nextOffset;
										}
										[strongSelf finishRequest];
									}];
}

- (void)finishRequest {
	if (self.loadCompletion) {
		void (^completion)(TGPublicForwardsModels *, NSError *) = self.loadCompletion;
		self.loadCompletion = nil;
		TGPublicForwardsModels *container = [[TGPublicForwardsModels alloc] init];
		container.models = [self.forwards copy];
		completion(container, nil);
		return;
	}
	self.list.models = [self.forwards copy];
	[self refreshScreen];
}

@end
