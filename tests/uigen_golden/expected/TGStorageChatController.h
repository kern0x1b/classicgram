#import "TGTableScreenController.h"
#import "TGStorageChatBridge.h"

@interface TGStorageChatController : TGTableScreenController

@property (nonatomic, weak) id<TGStorageChatBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStorageChatBridge>)bridge;

@end
