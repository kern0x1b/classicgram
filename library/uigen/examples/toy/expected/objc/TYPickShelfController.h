#import "TYTableScreenController.h"
#import "TYPickShelfBridge.h"

@interface TYPickShelfController : TYTableScreenController

@property (nonatomic, copy) void (^onPick)(id<TYPickShelfItem> item);

- (instancetype)initWithBridge:(id<TYPickShelfBridge>)bridge;

@end
