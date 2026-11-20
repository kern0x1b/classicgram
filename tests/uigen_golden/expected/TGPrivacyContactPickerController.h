#import "TGTableScreenController.h"
#import "TGPrivacyContactPickerBridge.h"

@interface TGPrivacyContactPickerController : TGTableScreenController

@property (nonatomic, weak) id<TGPrivacyContactPickerBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPrivacyContactPickerBridge>)bridge;

@end
