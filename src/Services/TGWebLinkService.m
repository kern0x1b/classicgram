#import "TDLib.h"
#import "TGBotService.h"
#import "TGChatService.h"
#import "TGClient+WebLinks.h"
#import "TGLinkPreviewFactory.h"
#import "TGMessageService.h"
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

+ (void)resolveInternalLinkWithUrl:(NSString *)url completion:(void (^)(TDInternalLinkType *_Nullable link, TDMessageLinkInfo *_Nullable messageInfo, TDError *_Nullable error))completion {
	[TGBotService internalLinkTypeWithLink:url completion:^(TDInternalLinkType *link, TDError *error) {
		if (error) {
			completion(nil, nil, error);
			return;
		}
		if (link.kind != TDInternalLinkTypeKindInternalLinkTypeMessage) {
			completion(link, nil, nil);
			return;
		}
		[TGMessageService messageLinkInfoWithUrl:url completion:^(TDMessageLinkInfo *info, TDError *messageError) {
			completion(link, info, messageError);
		}];
	}];
}

+ (void)chatForChatBoostLinkWithUrl:(NSString *)url completion:(void (^)(int64_t chatId, TDChat *_Nullable chat, TDError *_Nullable error))completion {
	[self chatBoostLinkInfoWithUrl:url completion:^(TDChatBoostLinkInfo *info, TDError *error) {
		if (error) {
			completion(0, nil, error);
			return;
		}
		int64_t resolvedChatId = info.chatId;
		if (!resolvedChatId) {
			completion(0, nil, nil);
			return;
		}
		[TGChatService chatWithChatId:resolvedChatId completion:^(TDChat *chat, TDError *chatError) {
			completion(resolvedChatId, chat, chatError);
		}];
	}];
}

+ (void)openExternalLinkWithUrl:(NSString *)url
				   confirmation:(void (^)(NSString *target, NSString *_Nullable domain))confirmation
					 completion:(void (^)(TDHttpUrl *_Nullable opened, TDError *_Nullable error))completion {
	[self externalLinkInfoWithLink:url completion:^(TDLoginUrlInfo *info, TDError *error) {
		if (error || !info) {
			completion(nil, error);
			return;
		}
		NSString *target = url;
		BOOL needsConfirmation = YES;
		NSString *domain = nil;
		if (info.kind == TDLoginUrlInfoKindLoginUrlInfoOpen) {
			TDLoginUrlInfoOpen *open = (TDLoginUrlInfoOpen *)info;
			target = open.url.length ? open.url : url;
			needsConfirmation = !open.skipConfirmation;
		} else if (info.kind == TDLoginUrlInfoKindLoginUrlInfoRequestConfirmation) {
			TDLoginUrlInfoRequestConfirmation *requestConfirmation = (TDLoginUrlInfoRequestConfirmation *)info;
			target = requestConfirmation.url.length ? requestConfirmation.url : url;
			domain = requestConfirmation.domain;
		}
		if (!needsConfirmation) {
			[self externalLinkWithLink:target allowWriteAccess:NO completion:completion];
			return;
		}
		confirmation(target, domain);
	}];
}

@end
