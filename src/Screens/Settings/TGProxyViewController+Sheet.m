#import "TGProxyViewController.h"
#import "TGNotificationCatalog.h"
#import "TGProxyListBridge.h"
#import "TGProxyFields.h"
#import "TGProxyEditController.h"
#import "TGProxyEditListBridge.h"
#import "TGProxyEditFields.h"
#import "TGFriendlyError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Network.h"
#import "TGProxyService.h"
#import "TGSettingsService.h"
#import "TGTheme.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGQRViewController.h"
#import "TGProxyLinkInText.h"
#import "TDLib.h"
#import "TGNetworkDerivation.h"
#import "TGProxyViewControllerInternal.h"

@implementation TGProxyViewController (Sheet)

- (void)showSheetForProxy:(TDAddedProxy *)proxy atRowWithIdentifier:(NSString *)identifier {
	self.pendingProxyId = proxy.identifier;

	NSMutableArray *actions = [NSMutableArray array];
	BOOL supported = TGProxyIsSupported(proxy);
	if (!proxy.isEnabled && supported) {
		TGActionSheetAction *useAction = [TGActionSheetAction alloc];
		[actions addObject:[useAction initWithTitle:TGStr_SocksProxySetup_UseProxy()
											 action:@"use"]];
	}
	if (supported)
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Edit() action:@"edit"]];
	TGActionSheetAction *linkAction = [TGActionSheetAction alloc];
	[actions addObject:[linkAction initWithTitle:TGStr_GroupInfo_InviteLink_CopyLink()
										  action:@"link"]];
	TGActionSheetAction *delAction = [TGActionSheetAction alloc];
	[actions addObject:[delAction initWithTitle:TGStr_Common_Delete()
										 action:@"delete"
										   type:TGActionSheetActionTypeDestructive]];
	TGActionSheetAction *cancelAction = [TGActionSheetAction alloc];
	[actions addObject:[cancelAction initWithTitle:TGStr_Common_Cancel()
											action:@"cancel"
											  type:TGActionSheetActionTypeCancel]];

	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	self.currentActionSheet = [sheet initWithTitle:TGProxyServerLine(proxy)
										   actions:actions
									   actionBlock:^(__unused id target, NSString *action) {
										   __strong typeof(weakSelf) strongSelf = weakSelf;
										   if (!strongSelf)
											   return;
										   strongSelf.currentActionSheet = nil;
										   TDAddedProxy *current = [strongSelf proxyWithId:strongSelf.pendingProxyId];
										   strongSelf.pendingProxyId = 0;
										   if (!current)
											   return;
										   if ([action isEqualToString:@"use"])
											   [strongSelf enableProxy:current];
										   else if ([action isEqualToString:@"edit"])
											   [strongSelf presentFormForProxy:current];
										   else if ([action isEqualToString:@"link"])
											   [strongSelf shareLinkForProxy:current];
										   else if ([action isEqualToString:@"delete"])
											   [strongSelf deleteProxy:current];
									   }
											target:self];
	[self.currentActionSheet tg_showFromRect:[self anchorRectForRowWithIdentifier:identifier]
									  inView:self.tableView];
}

- (CGRect)anchorRectForRowWithIdentifier:(NSString *)identifier {
	CGRect rect = [self rectForRowWithIdentifier:identifier];
	if (CGRectIsNull(rect) || CGRectIsEmpty(rect))
		return CGRectMake(CGRectGetMidX(self.tableView.bounds), CGRectGetMidY(self.tableView.bounds), 1, 1);
	return rect;
}

@end
