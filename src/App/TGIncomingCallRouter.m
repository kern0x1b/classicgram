#import "TGIncomingCallRouter.h"
#import "TGCall.h"
#import "TGCallViewController.h"
#import "TGContactsService.h"
#import "TGNotificationCatalog.h"
#import "TGSystemCall.h"

@interface TGIncomingCallRouter : NSObject
@end

@implementation TGIncomingCallRouter

- (void)callStateChanged {
	if ([TGCall shared].state != TGCallStatePending || [TGCall shared].outgoing)
		return;
	int64_t userId = [TGCall shared].peerUserId;
	[TGCallViewController presentForUserId:userId
									  name:[TGContactsService nameForUserId:userId]
								  outgoing:NO
									 video:NO];
}

@end

void TGWatchForIncomingCalls(void) {
	static TGIncomingCallRouter *router = nil;
	if (router)
		return;
	router = [[TGIncomingCallRouter alloc] init];
	[TGCallStateDidChange observeObject:nil queue:nil block:^{
		[router callStateChanged];
	}];
	[TGSystemCall install];
}
