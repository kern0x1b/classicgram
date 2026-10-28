#import <Foundation/Foundation.h>
#import "TGBlockedUsersScreen.h"

@class TGBlockedSender;

@interface TGBlockedUsersDataSource : NSObject <TGBlockedUsersScreenSource>

@property (nonatomic, strong) NSMutableArray *senders;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL canLoadMore;
@property (nonatomic, copy) dispatch_block_t onAdd;
@property (nonatomic, copy) dispatch_block_t onLoadMore;
@property (nonatomic, copy) void (^onUnblock)(TGBlockedSender *sender);

@end
