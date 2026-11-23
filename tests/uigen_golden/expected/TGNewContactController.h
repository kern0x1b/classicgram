#import "TGTableScreenController.h"
#import "TGNewContactBridge.h"

@interface TGNewContactController : TGTableScreenController

@property (nonatomic, weak) id<TGNewContactBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGNewContactBridge>)bridge;

@end
