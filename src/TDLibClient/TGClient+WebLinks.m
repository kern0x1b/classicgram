#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+WebLinks.h"
#import "TGFlattenWebLinks.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGWebLinkDerivation.h"
#import "TGWebPageDerivation.h"
#import "TDAcceptOauthRequest.h"
#import "TDCheckOauthRequestMatchCode.h"
#import "TDDeclineOauthRequest.h"
#import "TDDeepLinkInfo.h"
#import "TDError.h"
#import "TDFormattedText.h"
#import "TDGetDeepLinkInfo.h"
#import "TDGetExternalLink.h"
#import "TDGetExternalLinkInfo.h"
#import "TDGetFullRichMessage.h"
#import "TDGetInternalLink.h"
#import "TDGetInternalLinkType.h"
#import "TDGetLinkPreview.h"
#import "TDGetLoginUrl.h"
#import "TDGetLoginUrlInfo.h"
#import "TDGetOauthLinkInfo.h"
#import "TDGetRecentlyVisitedTMeUrls.h"
#import "TDGetWebPageInstantView.h"
#import "TDHttpUrl.h"
#import "TDInternalLinkType.h"
#import "TDInternalLinkTypePublicChat.h"
#import "TDLinkPreview.h"
#import "TDLinkPreviewOptions.h"
#import "TDLoginUrlInfo.h"
#import "TDOauthLinkInfo.h"
#import "TDOk.h"
#import "TDRichMessage.h"
#import "TDTMeUrls.h"
#import "TDWebPageInstantView.h"

static TDError *TGWebLinksFailure(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()];
}

@implementation TGClient (WebLinks)

#pragma mark - link routing

- (void)resolveLink:(NSString *)url
		 completion:(void (^)(NSDictionary *, TDError *))completion {
	if (url.length == 0) {
		if (completion)
			completion(nil, TGWebLinksFailure());
		return;
	}
	[self sendFunction:[[TDGetInternalLinkType alloc] initWithLink:url]
		typedCompletion:^(TDInternalLinkType *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSDictionary *info = TGWebLinkInternalInfo(result, url);
			if (!info) {
				completion(nil, TGWebLinksFailure());
				return;
			}
			completion(info, nil);
		}];
}

- (void)linkForInternalType:(TDInternalLinkType *)type
					 isHttp:(BOOL)isHttp
				 completion:(void (^)(NSString *, TDError *))completion {
	if (!type) {
		if (completion)
			completion(nil, TGWebLinksFailure());
		return;
	}
	[self sendFunction:[[TDGetInternalLink alloc] initWithType:type isHttp:isHttp]
		typedCompletion:^(TDHttpUrl *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			if (result.url.length == 0) {
				completion(nil, TGWebLinksFailure());
				return;
			}
			completion(result.url, nil);
		}];
}

- (void)publicLinkForUsername:(NSString *)username
				   completion:(void (^)(NSString *, TDError *))completion {
	NSString *name = username;
	if ([name hasPrefix:@"@"])
		name = [name substringFromIndex:1];
	if (name.length == 0) {
		if (completion)
			completion(nil, TGWebLinksFailure());
		return;
	}
	TDInternalLinkTypePublicChat *type = [[TDInternalLinkTypePublicChat alloc] initWithChatUsername:name
																						 draftText:@""
																						openProfile:NO];
	[self linkForInternalType:type isHttp:YES completion:completion];
}

#pragma mark - external links

- (void)externalLinkInfoForUrl:(NSString *)url
					completion:(void (^)(NSDictionary *, TDError *))completion {
	if (url.length == 0) {
		if (completion)
			completion(nil, TGWebLinksFailure());
		return;
	}
	[self sendFunction:[[TDGetExternalLinkInfo alloc] initWithLink:url]
		typedCompletion:^(TDLoginUrlInfo *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSDictionary *info = TGWebLinkLoginUrlInfo(result);
			if (!info) {
				completion(nil, TGWebLinksFailure());
				return;
			}
			completion(info, nil);
		}];
}

- (void)externalLinkForUrl:(NSString *)url
		  allowWriteAccess:(BOOL)allowWriteAccess
				completion:(void (^)(NSString *, TDError *))completion {
	if (url.length == 0) {
		if (completion)
			completion(nil, TGWebLinksFailure());
		return;
	}
	[self sendFunction:[[TDGetExternalLink alloc] initWithLink:url allowWriteAccess:allowWriteAccess]
		typedCompletion:^(TDHttpUrl *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			if (result.url.length == 0) {
				completion(nil, TGWebLinksFailure());
				return;
			}
			completion(result.url, nil);
		}];
}

- (void)loginUrlInfoForButton:(int64_t)buttonId
					inMessage:(int64_t)messageId
					   inChat:(int64_t)chatId
				   completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetLoginUrlInfo alloc] initWithChatId:chatId messageId:messageId buttonId:buttonId]
		typedCompletion:^(TDLoginUrlInfo *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSDictionary *info = TGWebLinkLoginUrlInfo(result);
			if (!info) {
				completion(nil, TGWebLinksFailure());
				return;
			}
			completion(info, nil);
		}];
}

- (void)loginUrlForButton:(int64_t)buttonId
				inMessage:(int64_t)messageId
				   inChat:(int64_t)chatId
		 allowWriteAccess:(BOOL)allowWriteAccess
			   completion:(void (^)(NSString *, TDError *))completion {
	[self sendFunction:[[TDGetLoginUrl alloc] initWithChatId:chatId
												   messageId:messageId
													buttonId:buttonId
											allowWriteAccess:allowWriteAccess]
		typedCompletion:^(TDHttpUrl *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			if (result.url.length == 0) {
				completion(nil, TGWebLinksFailure());
				return;
			}
			completion(result.url, nil);
		}];
}

- (void)deepLinkInfoForUrl:(NSString *)url
				completion:(void (^)(NSString *, BOOL, TDError *))completion {
	if (url.length == 0) {
		if (completion)
			completion(nil, NO, TGWebLinksFailure());
		return;
	}
	[self sendFunction:[[TDGetDeepLinkInfo alloc] initWithLink:url]
		typedCompletion:^(TDDeepLinkInfo *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, NO, error);
				return;
			}
			completion(TGWebLinkDeepLinkText(result), TGWebLinkDeepLinkNeedsUpdate(result), nil);
		}];
}

#pragma mark - third-party login (oauth)

- (void)oauthLinkInfoForUrl:(NSString *)url
				 completion:(void (^)(NSDictionary *, TDError *))completion {
	if (url.length == 0) {
		if (completion)
			completion(nil, TGWebLinksFailure());
		return;
	}
	[self sendFunction:[[TDGetOauthLinkInfo alloc] initWithUrl:url inAppOrigin:@""]
		typedCompletion:^(TDOauthLinkInfo *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSDictionary *info = TGWebLinkOauthInfo(result);
			if (!info) {
				completion(nil, TGWebLinksFailure());
				return;
			}
			completion(info, nil);
		}];
}

- (void)checkOauthMatchCode:(NSString *)matchCode
					 forUrl:(NSString *)url
				 completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDCheckOauthRequestMatchCode alloc] initWithUrl:url matchCode:matchCode]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)acceptOauthRequestForUrl:(NSString *)url
					   matchCode:(NSString *)matchCode
				allowWriteAccess:(BOOL)allowWriteAccess
		  allowPhoneNumberAccess:(BOOL)allowPhoneNumberAccess
					  completion:(void (^)(NSString *, TDError *))completion {
	[self sendFunction:[[TDAcceptOauthRequest alloc] initWithUrl:url
													   matchCode:matchCode
												allowWriteAccess:allowWriteAccess
										  allowPhoneNumberAccess:allowPhoneNumberAccess]
		typedCompletion:^(TDHttpUrl *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			if (result.url.length == 0) {
				completion(nil, TGWebLinksFailure());
				return;
			}
			completion(result.url, nil);
		}];
}

- (void)declineOauthRequestForUrl:(NSString *)url {
	[self sendFunction:[[TDDeclineOauthRequest alloc] initWithUrl:url] typedCompletion:nil];
}

#pragma mark - link previews

+ (TDLinkPreviewOptions *)linkPreviewOptionsDisabled:(BOOL)disabled
												 url:(NSString *)url
									 forceSmallMedia:(BOOL)forceSmall
									 forceLargeMedia:(BOOL)forceLarge
									   showAboveText:(BOOL)showAboveText {
	return [[TDLinkPreviewOptions alloc] initWithIsDisabled:disabled
														url:url
											forceSmallMedia:forceSmall && !forceLarge
											forceLargeMedia:forceLarge
											  showAboveText:showAboveText];
}

- (void)linkPreviewForText:(NSString *)text
			   withOptions:(TDLinkPreviewOptions *)options
				completion:(void (^)(NSDictionary *, TDError *))completion {
	if (text.length == 0) {
		if (completion)
			completion(nil, nil);
		return;
	}
	TDFormattedText *formatted = [[TDFormattedText alloc] initWithText:text entities:@[]];
	[self sendFunction:[[TDGetLinkPreview alloc] initWithText:formatted linkPreviewOptions:options]
		typedCompletion:^(TDLinkPreview *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGWebLinkPreview(result), nil);
		}];
}

#pragma mark - instant view

- (void)instantViewForUrl:(NSString *)url
				onlyLocal:(BOOL)onlyLocal
			   completion:(void (^)(NSDictionary *, TDError *))completion {
	if (url.length == 0) {
		if (completion)
			completion(nil, TGWebLinksFailure());
		return;
	}
	[self sendFunction:[[TDGetWebPageInstantView alloc] initWithUrl:url onlyLocal:onlyLocal]
		typedCompletion:^(TDWebPageInstantView *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableDictionary *view = [TGWebPageInstantView(result) mutableCopy];
			if (!view) {
				completion(nil, TGWebLinksFailure());
				return;
			}
			TDInternalLinkType *feedback = result.feedbackLink;
			if (!feedback) {
				completion(view, nil);
				return;
			}
			[self linkForInternalType:feedback
							   isHttp:YES
						   completion:^(NSString *feedbackLink, TDError *feedbackError) {
							   if (feedbackError) {
								   completion(nil, feedbackError);
								   return;
							   }
							   TGWebPageSetString(view, @"feedbackLink", feedbackLink);
							   completion(view, nil);
						   }];
		}];
}

- (void)instantViewForUrl:(NSString *)url
			   completion:(void (^)(NSDictionary *, TDError *))completion {
	if (url.length == 0) {
		if (completion)
			completion(nil, TGWebLinksFailure());
		return;
	}
	[self instantViewForUrl:url onlyLocal:YES completion:^(NSDictionary *cached, TDError *cacheError) {
		if (cached && [cached[@"isFull"] boolValue] && [cached[@"blocks"] count]) {
			if (completion)
				completion(cached, nil);
			return;
		}
		[self instantViewForUrl:url onlyLocal:NO completion:^(NSDictionary *fresh, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(fresh, nil);
		}];
	}];
}

#pragma mark - rich messages

+ (NSArray *)flattenedPageBlocks:(NSArray *)rawBlocks {
	return TGWLBlocks(rawBlocks);
}

- (void)fullRichMessageForMessage:(int64_t)messageId
						   inChat:(int64_t)chatId
					   completion:(void (^)(NSArray *, BOOL, TDError *))completion {
	[self sendFunction:[[TDGetFullRichMessage alloc] initWithChatId:chatId messageId:messageId]
		typedCompletion:^(TDRichMessage *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, NO, error);
				return;
			}
			completion(TGWebPageBlocks(result.blocks), result.isRtl, nil);
		}];
}

#pragma mark - misc t.me

- (void)recentlyVisitedTMeUrlsWithReferrer:(NSString *)referrer
								completion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetRecentlyVisitedTMeUrls alloc] initWithReferrer:referrer]
		typedCompletion:^(TDTMeUrls *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGWebLinkTMeUrls(result.urls), nil);
		}];
}

@end
