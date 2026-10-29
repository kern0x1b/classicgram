#import <Foundation/Foundation.h>
#import "TGLinkJoinsScreen.h"

@class TDChatInviteLinkMember;

@interface TGLinkJoinsDataSource : NSObject <TGLinkJoinsScreenSource>

@property (nonatomic, strong) NSArray<TDChatInviteLinkMember *> *members;
@property (nonatomic, assign) NSInteger total;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL exhausted;
@property (nonatomic, copy) dispatch_block_t onLoadMore;
@property (nonatomic, copy) void (^onOpen)(TDChatInviteLinkMember *member);

@end
