#import <Foundation/Foundation.h>
#import "TGPollOptionVotersContent.h"

@protocol TGPollOptionVotersItem <NSObject>

@property (nonatomic, readonly, assign) long long chatId;
@property (nonatomic, readonly, assign) BOOL isChat;
@property (nonatomic, readonly, assign) BOOL isUser;
@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) long long userId;

@end

@protocol TGPollOptionVotersBridge <NSObject>

- (TGPollOptionVotersContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (BOOL)isLoading;
- (BOOL)didFail;
- (BOOL)canLoadMore;
- (void)loadFirstPage;
- (void)loadMoreVoters;

@end
