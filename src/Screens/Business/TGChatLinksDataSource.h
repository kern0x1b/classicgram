#import <Foundation/Foundation.h>
#import "TGChatLinksScreen.h"

@interface TGChatLinksDataSource : NSObject <TGChatLinksScreenSource>

@property (nonatomic, strong) NSArray *links;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) NSInteger linkLimit;
@property (nonatomic, copy) dispatch_block_t onCreate;
@property (nonatomic, copy) dispatch_block_t onLimitReached;
@property (nonatomic, copy) void (^onLinkTapped)(NSInteger index);
@property (nonatomic, copy) void (^onDelete)(NSDictionary *link);

@end
