#import <Foundation/Foundation.h>
#import "TGBlockedUsersContent.h"

@protocol TGBlockedUsersItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) long long senderId;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGBlockedUsersBridge <NSObject>

- (TGBlockedUsersContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)isLoading;
- (BOOL)loadFailedNotice;
- (BOOL)canLoadMore;
- (void)addSender;
- (void)loadMoreSenders;
- (void)unblockSenderAt:(NSInteger)value;

@end
