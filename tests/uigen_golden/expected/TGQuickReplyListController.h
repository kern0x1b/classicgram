#import "TGTableScreenController.h"
#import "TGQuickReplyListBridge.h"

@interface TGQuickReplyListController : TGTableScreenController

@property (nonatomic, weak) id<TGQuickReplyListBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGQuickReplyListBridge>)bridge;

@end
