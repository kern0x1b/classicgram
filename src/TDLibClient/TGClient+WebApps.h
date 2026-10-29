#import "TGClient.h"

@class TDError;
@class TDThemeParameters;

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (WebApps)

- (void)webAppUrlForBot:(int64_t)botUserId
					url:(NSString *)url
				  theme:(nullable TDThemeParameters *)theme
			 completion:(void (^ _Nullable)(NSString * _Nullable webAppUrl, TDError * _Nullable error))completion;

- (void)openWebAppInChat:(int64_t)chatId
			   botUserId:(int64_t)botUserId
					 url:(NSString *)url
				   theme:(nullable TDThemeParameters *)theme
			  completion:(void (^ _Nullable)(int64_t launchId, NSString * _Nullable webAppUrl, TDError * _Nullable error))completion;

- (void)closeWebAppLaunch:(int64_t)launchId;

@end

NS_ASSUME_NONNULL_END
