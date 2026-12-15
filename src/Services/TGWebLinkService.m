#import "TDLib.h"
#import "TGClient+WebLinks.h"
#import "TGLinkPreviewFactory.h"
#import "TGStrings.h"
#import "TGWebLinkService.h"

static TDError *TGWebLinkFailure(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()];
}

@implementation TGWebLinkService

+ (void)publicLinkForUsername:(NSString *)username completion:(void (^)(NSString *_Nullable link, TDError *_Nullable error))completion {
	NSString *name = username;
	if ([name hasPrefix:@"@"])
		name = [name substringFromIndex:1];
	if (name.length == 0) {
		completion(nil, TGWebLinkFailure());
		return;
	}
	TDInternalLinkTypePublicChat *type = [[TDInternalLinkTypePublicChat alloc] initWithChatUsername:name draftText:@"" openProfile:NO unpaidMessagesToken:@""];
	[self internalLinkWithType:type isHttp:YES completion:^(TDHttpUrl *result, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (result.url.length == 0) {
			completion(nil, TGWebLinkFailure());
			return;
		}
		completion(result.url, nil);
	}];
}

+ (void)linkPreviewForText:(NSString *)text
					   url:(NSString *)url
		   forceSmallMedia:(BOOL)forceSmallMedia
		   forceLargeMedia:(BOOL)forceLargeMedia
			 showAboveText:(BOOL)showAboveText
				completion:(void (^)(TDLinkPreview *_Nullable preview, TDError *_Nullable error))completion {
	TDLinkPreviewOptions *options = [TGLinkPreviewFactory linkPreviewOptionsDisabled:NO
																	 url:url
														 forceSmallMedia:forceSmallMedia
														 forceLargeMedia:forceLargeMedia
														   showAboveText:showAboveText];
	TDFormattedText *formatted = [[TDFormattedText alloc] initWithText:text entities:@[]];
	[self linkPreviewWithText:formatted linkPreviewOptions:options completion:completion];
}

@end
