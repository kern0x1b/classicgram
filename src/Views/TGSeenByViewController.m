#import "TGSeenByViewController.h"
#import "TGSeenByDataSource.h"
#import "TGSeenByScreen.h"
#import "TGClient.h"
#import "TGClient+Messages.h"

static const NSTimeInterval kSeenByRefreshInterval = 5.0;

@interface TGSeenByViewController ()
@property (nonatomic, strong) TGSeenByDataSource *source;
@property (nonatomic, assign) int64_t messageId;
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, strong) NSTimer *refreshTimer;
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
	[self startRefreshTimer];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self stopRefreshTimer];
}

- (void)dealloc {
	[self stopRefreshTimer];
}

- (void)startRefreshTimer {
	[self stopRefreshTimer];
	self.refreshTimer = [NSTimer scheduledTimerWithTimeInterval:kSeenByRefreshInterval
														 target:self
													   selector:@selector(fetchViewers)
													   userInfo:nil
														repeats:YES];
}

- (void)stopRefreshTimer {
	[self.refreshTimer invalidate];
	self.refreshTimer = nil;
}

- (void)fetchViewers {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] viewersOfMessage:self.messageId inChat:self.chatId completion:^(NSArray *viewers, NSString *unavailableReason) {
		TGSeenByViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.source.viewers = [viewers isKindOfClass:[NSArray class]] ? viewers : @[];
		strongSelf.source.unavailableReason = unavailableReason;
		strongSelf.source.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

@end
