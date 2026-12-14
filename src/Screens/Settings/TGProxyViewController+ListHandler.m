#import "TGProxyViewController+ListHandler.h"
#import "TGProxyViewControllerInternal.h"
#import "TGProxyFields.h"
#import "TDLib.h"
#import "TGProxyViewController+Actions.h"
#import "TGProxyViewController+Form.h"
#import "TGProxyViewController+Import.h"
#import "TGProxyViewController+Sheet.h"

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
