#import "TGBusinessChatLinkEditScreenController.h"
#import "TGBusinessChatLinkEditScreenBridge.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGSnackbar.h"

@implementation TGBusinessChatLinkEditScreenController

- (instancetype)initWithLink:(TDBusinessChatLink *)link {
	TGBusinessChatLinkEditScreenBridge *bridge = [[TGBusinessChatLinkEditScreenBridge alloc] initWithLink:link];
	self = [super initWithBridge:bridge];
	if (self) {
		__weak typeof(self) weakSelf = self;
		bridge.onChanged = ^{
			[weakSelf refreshScreen];
		};
		bridge.onSaved = ^{
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			void (^onSaved)(void) = strongSelf.onSaved;
			[strongSelf.navigationController popViewControllerAnimated:YES];
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Business_Links_EditLinkToastSaved()
						   seconds:2
						  onCommit:nil];
			if (onSaved)
				onSaved();
		};
	}
	return self;
}

@end
