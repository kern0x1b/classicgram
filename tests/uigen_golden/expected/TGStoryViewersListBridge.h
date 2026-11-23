#import <Foundation/Foundation.h>
#import "TGStoryViewersBridge.h"

@class NSDictionary;

@protocol TGStoryViewersListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (NSString *)footerText;
- (BOOL)canLoadMore;
- (BOOL)showsRetry;
- (void)loadMore;
- (void)retryLoad;
- (void)sortPressed;

@end

@interface TGStoryViewersListItem : NSObject <TGStoryViewersItem>

@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) long long viewerId;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGStoryViewersListBridge : NSObject <TGStoryViewersBridge>

@property (nonatomic, weak) id<TGStoryViewersListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
