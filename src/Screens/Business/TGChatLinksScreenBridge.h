#import <Foundation/Foundation.h>
#import "TGChatLinksBridge.h"

@class TDBusinessChatLink;
@class TDError;

@interface TGChatLinksScreenBridge : NSObject <TGChatLinksBridge>

@property (nonatomic, copy) void (^loader)(void (^completion)(NSArray<TDBusinessChatLink *> *links, TDError *error));
@property (nonatomic, strong) NSArray<TDBusinessChatLink *> *links;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) NSInteger linkLimit;
@property (nonatomic, copy) dispatch_block_t onCreate;
@property (nonatomic, copy) dispatch_block_t onLimitReached;
@property (nonatomic, copy) void (^onLinkTapped)(NSInteger index);
@property (nonatomic, copy) void (^onDelete)(TDBusinessChatLink *link);

@end
