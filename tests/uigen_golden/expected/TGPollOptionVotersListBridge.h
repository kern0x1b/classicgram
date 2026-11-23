#import <Foundation/Foundation.h>
#import "TGPollOptionVotersBridge.h"

@class NSDictionary;

@protocol TGPollOptionVotersListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (NSString *)screenTitle;
- (BOOL)isLoading;
- (BOOL)didFail;
- (BOOL)canLoadMore;
- (void)loadFirstPage;
- (void)loadMoreVoters;

@end

@interface TGPollOptionVotersListItem : NSObject <TGPollOptionVotersItem>

@property (nonatomic, assign) long long chatId;
@property (nonatomic, assign) BOOL isChat;
@property (nonatomic, assign) BOOL isUser;
@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) long long userId;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGPollOptionVotersListBridge : NSObject <TGPollOptionVotersBridge>

@property (nonatomic, weak) id<TGPollOptionVotersListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
