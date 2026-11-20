#import <Foundation/Foundation.h>
#import "TGBlockedUsersBridge.h"

@class TGBlockedSender;

@protocol TGBlockedUsersListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (BOOL)isLoading;
- (BOOL)loadFailedNotice;
- (BOOL)canLoadMore;
- (void)addSender;
- (void)loadMoreSenders;
- (void)unblockSenderAt:(NSInteger)value;

@end

@interface TGBlockedUsersListItem : NSObject <TGBlockedUsersItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) long long senderId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGBlockedSender *model;

@end

@interface TGBlockedUsersListBridge : NSObject <TGBlockedUsersBridge>

@property (nonatomic, weak) id<TGBlockedUsersListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
