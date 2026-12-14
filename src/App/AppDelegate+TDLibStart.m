#import "AppDelegate+Private.h"
#import "TGClient.h"
#import "TGDatabaseEncryptionKey.h"
#import "TGFloodWaitText.h"
#import "TGLaunchSafety.h"
#import "TGLaunchTiming.h"
#import "TGNotificationCatalog.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"

@implementation AppDelegate (TDLibStart)

- (void)finishAccountSlotRecovery {
	[self.appCoordinator applyKnownAuthState];
	if (TGLaunchSafeMode()) {
		self.tdlibStartDeferred = YES;
	} else {
		[self scheduleTDLibStart];
	}
}

- (void)scheduleTDLibStart {
	self.tdlibStartPending = YES;
	if (!self.appCoordinator.chatListWillLayOut) {
		[self startTDLibAfterFirstLayout];
		return;
	}
	[TGChatListFirstLayoutCommitted observe:^{
		[self startTDLibAfterFirstLayout];
	}];
}

#pragma mark - TDLib

- (void)startTDLibAfterFirstLayout {
	if (!self.tdlibStartPending)
		return;
	self.tdlibStartPending = NO;
	TGMarkLaunchStage(@"tdlib start after first commit");
	[self startTDLib];
}

- (void)startTDLib {
	__weak typeof(self) weakSelf = self;

	self.floodWaitObserverToken = [TGClientFloodWait
		observeObject:nil
				queue:[NSOperationQueue mainQueue]
				block:^(TGClientFloodWaitPayload *payload) {
					AppDelegate *strongSelf = weakSelf;
					NSString *text = TGFloodWaitNoticeText(payload.seconds);
					if (!text.length || !strongSelf.window.rootViewController.view)
						return;
					[TGSnackbar showInView:strongSelf.window.rootViewController.view
									  text:text
								   seconds:3
								  onCommit:nil];
				}];

	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		BOOL started = [TGSettingsService start];
		if (!started)
			NSLog(@"TDLib unavailable - libtdjson.dylib missing or unloadable");
	});
}

@end
