#import <UIKit/UIKit.h>
<<<<<<<< HEAD:src/Screens/Business/TGChatLinkEditViewController.h
#import "TGChatLinkEditController.h"

@class TDBusinessChatLink;

@interface TGChatLinkEditViewController : TGChatLinkEditController
========
#import "TGBusinessChatLinkEditController.h"

@class TDBusinessChatLink;

@interface TGBusinessChatLinkEditScreenController : TGBusinessChatLinkEditController
>>>>>>>> origin/issue-56-business-chat-link-form:src/Screens/Business/TGBusinessChatLinkEditScreenController.h

- (instancetype)initWithLink:(TDBusinessChatLink *)link;

@property (nonatomic, copy) void (^onSaved)(void);

@end
