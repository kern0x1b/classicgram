#import <Foundation/Foundation.h>
#import "TGPublicForwardsContent.h"

@protocol TGPublicForwardsItem <NSObject>

@property (nonatomic, readonly, assign) long long chatId;
@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGPublicForwardsBridge <NSObject>

- (TGPublicForwardsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)isLoading;
- (BOOL)didFail;
- (BOOL)canLoadMore;
- (void)loadMoreForwards;
- (void)refresh;

@end
