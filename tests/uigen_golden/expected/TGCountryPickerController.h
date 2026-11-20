#import "TGTableScreenController.h"
#import "TGCountryPickerBridge.h"

@interface TGCountryPickerController : TGTableScreenController

@property (nonatomic, weak) id<TGCountryPickerBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGCountryPickerBridge>)bridge;

@end
