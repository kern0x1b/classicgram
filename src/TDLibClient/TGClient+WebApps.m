#import "TGClient+WebApps.h"
#import "TGClient+TypedAnswer.h"
#import "TDLib.h"
#import "TDError.h"

static NSString *const TGWebAppApplicationName = @"telegram_classic";

static TDWebAppOpenParameters *TGWebAppOpenParametersFor(TDThemeParameters *theme) {
	return [[TDWebAppOpenParameters alloc] initWithTheme:theme applicationName:TGWebAppApplicationName mode:nil];
}

@implementation TGClient (WebApps)

- (void)webAppUrlForBot:(int64_t)botUserId
					url:(NSString *)url
				  theme:(TDThemeParameters *)theme
			 completion:(void (^)(NSString *webAppUrl, TDError *error))completion {
	[self sendFunction:[[TDGetWebAppUrl alloc] initWithBotUserId:botUserId
															 url:url
													  parameters:TGWebAppOpenParametersFor(theme)]
		typedCompletion:^(TDWebAppUrl *result, TDError *error) {
			if (completion)
				completion(result.url, error);
		}];
}

- (void)openWebAppInChat:(int64_t)chatId
			   botUserId:(int64_t)botUserId
					 url:(NSString *)url
				   theme:(TDThemeParameters *)theme
			  completion:(void (^)(int64_t launchId, NSString *webAppUrl, TDError *error))completion {
	[self sendFunction:[[TDOpenWebApp alloc] initWithChatId:chatId
												 botUserId:botUserId
													   url:url
												   topicId:nil
												   replyTo:nil
												parameters:TGWebAppOpenParametersFor(theme)]
		typedCompletion:^(TDWebAppInfo *result, TDError *error) {
			if (completion)
				completion(result.launchId, result.url.url, error);
		}];
}

- (void)closeWebAppLaunch:(int64_t)launchId {
	[self sendFunction:[[TDCloseWebApp alloc] initWithWebAppLaunchId:launchId] completion:nil];
}

@end
