#import <Foundation/Foundation.h>
#import "TGBusinessChatLinkEditBridge.h"

@class TDBusinessChatLink;

@interface TGBusinessChatLinkEditScreenBridge : NSObject <TGBusinessChatLinkEditBridge>

- (instancetype)initWithLink:(TDBusinessChatLink *)link;

@property (nonatomic, copy) void (^onChanged)(void);
@property (nonatomic, copy) void (^onSaved)(void);

@end
