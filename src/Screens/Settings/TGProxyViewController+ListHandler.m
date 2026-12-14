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

@implementation TGProxyViewController (ListHandler)

- (void)selectModel:(NSDictionary *)model {
	if (TGProxyIsDirect(model[@"isDirect"]))
		[self disable];
	else
		[self enableProxy:model[@"proxy"]];
}

- (void)longPressModel:(NSDictionary *)model {
	[self showSheetForProxy:model[@"proxy"] atRowWithIdentifier:TGProxyIdentifier(model[@"identifier"])];
}

- (void)removeModel:(NSDictionary *)model {
	[self deleteProxy:model[@"proxy"]];
}

- (void)addTapped {
	[self presentFormForProxy:nil];
}

- (void)scanTapped {
	[self scanProxyCode];
}

- (void)pasteTapped {
	[self addFromPasteboardLink];
}

@end
