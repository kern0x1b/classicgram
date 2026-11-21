#import "TGTableScreenController.h"
#import "TGForwardPickerBridge.h"

@interface TGForwardPickerController : TGTableScreenController

@property (nonatomic, weak) id<TGForwardPickerBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGForwardPickerBridge>)bridge;

@end
