#import <Foundation/Foundation.h>
#import "TGStoryViewersContent.h"

@protocol TGStoryViewersItem <NSObject>

@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) long long viewerId;

@end

@protocol TGStoryViewersBridge <NSObject>

- (TGStoryViewersContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)footerText;
- (BOOL)canLoadMore;
- (BOOL)showsRetry;
- (void)loadMore;
- (void)retryLoad;
- (void)sortPressed;
- (void)selectItem:(id<TGStoryViewersItem>)item;

@end
