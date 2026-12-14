#import "TGSeenByViewController.h"
#import "TGSeenByListBridge.h"
#import "TGSeenByModels.h"
#import "TGSeenByStatusText.h"
#import "TGMessageService.h"
#import "TGNotificationCatalog.h"

@interface TGSeenByViewController () <TGSeenByListHandler>
@property (nonatomic, strong) TGSeenByListBridge *list;
@property (nonatomic, copy) NSString *unavailableReason;
@property (nonatomic, assign) int64_t messageId;
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, assign) NSInteger fetchGeneration;
@property (nonatomic, strong) id readStateObserverToken;
@property (nonatomic, strong) id interactionObserverToken;
@end

@implementation TGSeenByViewController

- (id)initWithMessageId:(int64_t)messageId chatId:(int64_t)chatId {
	TGSeenByListBridge *list = [[TGSeenByListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		self.messageId = messageId;
		self.chatId = chatId;
	}
	return self;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self startObservingChanges];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self stopObservingChanges];
}

- (void)dealloc {
	[self stopObservingChanges];
}

- (void)startObservingChanges {
	if (self.readStateObserverToken)
		return;
	__weak typeof(self) weakSelf = self;
	self.readStateObserverToken = [TGChatReadOutboxDidChange observeOnMainQueue:^(TGChatReadOutboxDidChangePayload *payload) {
		TGSeenByViewController *strongSelf = weakSelf;
		if (strongSelf && payload.chatId == strongSelf.chatId)
			[strongSelf reloadViewers];
	}];
	self.interactionObserverToken = [TGMessageInteractionInfoDidChange observeOnMainQueue:^(TGMessageInteractionInfoDidChangePayload *payload) {
		TGSeenByViewController *strongSelf = weakSelf;
		if (strongSelf && payload.chatId == strongSelf.chatId && payload.messageId == strongSelf.messageId)
			[strongSelf reloadViewers];
	}];
}

- (void)stopObservingChanges {
	NSNotificationCenter *centre = [NSNotificationCenter defaultCenter];
	if (self.readStateObserverToken)
		[centre removeObserver:self.readStateObserverToken];
	if (self.interactionObserverToken)
		[centre removeObserver:self.interactionObserverToken];
	self.readStateObserverToken = nil;
	self.interactionObserverToken = nil;
}

- (void)fetchViewers:(void (^)(NSArray *viewers))completion {
	NSInteger generation = ++self.fetchGeneration;
	__weak typeof(self) weakSelf = self;
	[TGMessageService viewersOfMessage:self.messageId inChat:self.chatId completion:^(NSArray *viewers, NSString *unavailableReason) {
		TGSeenByViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.fetchGeneration != generation)
			return;
		strongSelf.unavailableReason = unavailableReason;
		completion(viewers);
	}];
}

- (void)loadModelsWithCompletion:(void (^)(TGSeenByModels *container, NSError *error))completion {
	[self fetchViewers:^(NSArray *viewers) {
		TGSeenByModels *container = [[TGSeenByModels alloc] init];
		container.models = viewers;
		completion(container, nil);
	}];
}

- (void)reloadViewers {
	__weak typeof(self) weakSelf = self;
	[self fetchViewers:^(NSArray *viewers) {
		weakSelf.list.models = viewers;
		[weakSelf refreshScreen];
	}];
}

- (NSString *)statusText {
	if (self.list.models.count)
		return nil;
	return TGSeenByStatusText(self.unavailableReason);
}

@end
