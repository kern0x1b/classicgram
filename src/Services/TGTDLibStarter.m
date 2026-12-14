#import "TGTDLibStarter.h"
#import "TGLaunchSafety.h"
#import "TGLaunchTiming.h"
#import "TGNotificationCatalog.h"
#import "TGSettingsService.h"

@interface TGTDLibStarter ()

@property (nonatomic, assign) BOOL pending;
@property (nonatomic, assign) BOOL deferred;
@property (nonatomic, strong) id slotRecoveredObserverToken;

@end

@implementation TGTDLibStarter

- (instancetype)init {
	self = [super init];
	if (self) {
		__weak typeof(self) weakSelf = self;
		self.slotRecoveredObserverToken = [TGAccountSlotRecovered observe:^(TGAccountSlotRecoveredPayload *payload) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (TGLaunchSafeMode())
				[strongSelf deferStart];
			else
				[strongSelf scheduleStartWaitingForFirstLayout:payload.waitsForFirstLayout];
		}];
	}
	return self;
}

- (void)dealloc {
	if (self.slotRecoveredObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.slotRecoveredObserverToken];
}

- (void)scheduleStartWaitingForFirstLayout:(BOOL)waitsForFirstLayout {
	self.pending = YES;
	if (!waitsForFirstLayout) {
		[self startIfPending];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGChatListFirstLayoutCommitted observe:^{
		[weakSelf startIfPending];
	}];
}

- (void)deferStart {
	self.deferred = YES;
}

- (void)startIfPending {
	if (!self.pending)
		return;
	self.pending = NO;
	TGMarkLaunchStage(@"tdlib start after first commit");
	[self startTDLib];
}

- (void)startIfDeferred {
	if (!self.deferred)
		return;
	self.deferred = NO;
	[self startTDLib];
}

- (void)startTDLib {
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		BOOL started = [TGSettingsService start];
		if (!started)
			NSLog(@"TDLib unavailable - libtdjson.dylib missing or unloadable");
	});
}

@end
