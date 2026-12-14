#import "TGLoginViewController.h"
#import "TGCountryPickerViewController.h"
#import <QuartzCore/QuartzCore.h>
#import "TGLoginViewControllerInternal.h"

@implementation TGLoginViewController

- (void)dealloc {
	[self tearDownTextInput];
}

@dynamic busy;

@end
