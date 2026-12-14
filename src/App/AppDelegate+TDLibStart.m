#import "AppDelegate+Private.h"
#import "TGClient.h"
#import "TGDatabaseEncryptionKey.h"
#import "TGFloodWaitText.h"
#import "TGLaunchTiming.h"
#import "TGNotificationCatalog.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"

@implementation AppDelegate (TDLibStart)

- (void)scheduleTDLibStart {
	self.tdlibStartPending = YES;
	if (!self.chatListWillLayOut) {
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
	TGClient *tg = [TGClient shared];
	__weak typeof(self) weakSelf = self;

	self.authStateObserverToken = [TGAuthStateDidChange
		observeOnMainQueue:^(TGAuthStateDidChangePayload *payload) {
			AppDelegate *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf applyAuthState:(TGAuthState)payload.authState];
		}];

	self.clientErrorObserverToken = [TGClientError observeOnMainQueue:^(TGClientErrorPayload *payload) {
		AppDelegate *strongSelf = weakSelf;
		NSString *msg = payload.message;
		[strongSelf.loginCoordinator.loginViewController setBusy:NO];
		if (payload.resetsLocalData)
			[strongSelf confirmResetLocalDataWithMessage:msg];
		else if ([TGClient shared].databaseKeyFailure != TGDatabaseEncryptionKeyErrorNone)
			[strongSelf showDatabaseKeyFailureWithMessage:msg];
		else
			[strongSelf showMessage:msg];
	}];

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
