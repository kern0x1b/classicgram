#import "TYTableScreenController.h"
#import "TYPickShelfBridge.h"

@interface TYPickShelfController : TYTableScreenController

@property (nonatomic, copy) void (^onPick)(id<TYPickShelfItem> item);

@property (nonatomic, weak) id<TYPickShelfBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TYPickShelfBridge>)bridge;

@end
