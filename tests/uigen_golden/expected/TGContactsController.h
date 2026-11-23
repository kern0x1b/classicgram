#import "TGTableScreenController.h"
#import "TGContactsBridge.h"

@interface TGContactsController : TGTableScreenController

@property (nonatomic, weak) id<TGContactsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGContactsBridge>)bridge;

@end
