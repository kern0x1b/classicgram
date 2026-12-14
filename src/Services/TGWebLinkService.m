#import "TDLib.h"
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

@end
