#import "TGTableScreenController.h"
#import "TGLoginPhoneBridge.h"

@interface TGLoginPhoneController : TGTableScreenController

@property (nonatomic, weak) id<TGLoginPhoneBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGLoginPhoneBridge>)bridge;

@end
