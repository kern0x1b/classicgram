#import "TGTableScreenController.h"
#import "TGCommonGroupsBridge.h"

@interface TGCommonGroupsController : TGTableScreenController

@property (nonatomic, weak) id<TGCommonGroupsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGCommonGroupsBridge>)bridge;

@end
