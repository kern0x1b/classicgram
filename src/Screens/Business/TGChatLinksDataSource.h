#import <Foundation/Foundation.h>
#import "TGChatLinksScreen.h"

@class TDBusinessChatLink;

@interface TGChatLinksDataSource : NSObject <TGChatLinksScreenSource>

@property (nonatomic, strong) NSArray<TDBusinessChatLink *> *links;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) NSInteger linkLimit;
@property (nonatomic, copy) dispatch_block_t onCreate;
@property (nonatomic, copy) dispatch_block_t onLimitReached;
@property (nonatomic, copy) void (^onLinkTapped)(NSInteger index);
@property (nonatomic, copy) void (^onDelete)(TDBusinessChatLink *link);

@end
