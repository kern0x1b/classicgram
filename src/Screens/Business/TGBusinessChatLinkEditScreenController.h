#import <UIKit/UIKit.h>
#import "TGBusinessChatLinkEditController.h"

@class TDBusinessChatLink;

@interface TGBusinessChatLinkEditScreenController : TGBusinessChatLinkEditController

- (instancetype)initWithLink:(TDBusinessChatLink *)link;

@property (nonatomic, copy) void (^onSaved)(void);

@end
