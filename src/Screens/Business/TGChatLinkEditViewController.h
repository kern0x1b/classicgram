#import <UIKit/UIKit.h>
#import "TGChatLinkEditController.h"

@class TDBusinessChatLink;

@interface TGChatLinkEditViewController : TGChatLinkEditController

- (instancetype)initWithLink:(TDBusinessChatLink *)link;

@property (nonatomic, copy) void (^onSaved)(void);

@end
