#import "TGSeenByViewController.h"
#import "TGSeenByDataSource.h"
#import "TGSeenByScreen.h"
#import "TGClient.h"
#import "TGClient+Messages.h"

@interface TGSeenByViewController ()
@property (nonatomic, strong) TGSeenByDataSource *source;
@property (nonatomic, assign) int64_t messageId;
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, assign) NSInteger fetchGeneration;
@property (nonatomic, strong) id readStateObserverToken;
@property (nonatomic, strong) id interactionObserverToken;
@end

@implementation TGSeenByViewController

- (id)initWithMessageId:(int64_t)messageId chatId:(int64_t)chatId {
	TGSeenByDataSource *source = [[TGSeenByDataSource alloc] init];
	source.viewers = @[];
	self = [super initWithBuilder:^{ return TGSeenByScreenBuild(source); } style:TGSeenByScreenStyle()];
	if (self) {
		self.source = source;
		self.messageId = messageId;
		self.chatId = chatId;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self fetchViewers];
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
	NSNotificationCenter *centre = [NSNotificationCenter defaultCenter];
	NSOperationQueue *main = [NSOperationQueue mainQueue];
	__weak typeof(self) weakSelf = self;
	self.readStateObserverToken = [centre addObserverForName:TGChatReadOutboxDidChangeNotification
													  object:nil
													   queue:main
												  usingBlock:^(NSNotification *note) {
		TGSeenByViewController *strongSelf = weakSelf;
		if (strongSelf && [note.object longLongValue] == strongSelf.chatId)
			[strongSelf fetchViewers];
	}];
	self.interactionObserverToken = [centre addObserverForName:TGMessageInteractionInfoDidChangeNotification
														object:nil
														 queue:main
													usingBlock:^(NSNotification *note) {
		TGSeenByViewController *strongSelf = weakSelf;
		NSDictionary *payload = note.object;
		if (strongSelf && [payload[@"chatId"] longLongValue] == strongSelf.chatId
			&& [payload[@"messageId"] longLongValue] == strongSelf.messageId)
			[strongSelf fetchViewers];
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

- (void)fetchViewers {
	NSInteger generation = ++self.fetchGeneration;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] viewersOfMessage:self.messageId inChat:self.chatId completion:^(NSArray *viewers, NSString *unavailableReason) {
		TGSeenByViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.fetchGeneration != generation)
			return;
		strongSelf.source.viewers = [viewers isKindOfClass:[NSArray class]] ? viewers : @[];
		strongSelf.source.unavailableReason = unavailableReason;
		strongSelf.source.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

@end
