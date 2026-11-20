#import <Foundation/Foundation.h>
#import "TGPublicForwardsBridge.h"

@class NSDictionary;

@protocol TGPublicForwardsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (BOOL)isLoading;
- (BOOL)didFail;
- (BOOL)canLoadMore;
- (void)loadMoreForwards;
- (void)refresh;

@end

@interface TGPublicForwardsListItem : NSObject <TGPublicForwardsItem>

@property (nonatomic, assign) long long chatId;
@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGPublicForwardsListBridge : NSObject <TGPublicForwardsBridge>

@property (nonatomic, weak) id<TGPublicForwardsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
