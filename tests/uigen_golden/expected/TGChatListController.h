#import "TGTableScreenController.h"
#import "TGChatListBridge.h"

@interface TGChatListController : TGTableScreenController

@property (nonatomic, weak) id<TGChatListBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGChatListBridge>)bridge;

@end
