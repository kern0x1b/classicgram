#import <UIKit/UIKit.h>

@class TDBusinessChatLink;

@interface TGBusinessChatLinkEditViewController : UIViewController

- (instancetype)initWithLink:(TDBusinessChatLink *)link;

@property (nonatomic, copy) void (^onSaved)(void);

@end
