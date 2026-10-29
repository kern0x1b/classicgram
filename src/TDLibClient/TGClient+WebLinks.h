#import "TGClient.h"

@class TDError;
@class TDInternalLinkType;
@class TDLinkPreviewOptions;
@class TDLoginUrlInfo;
@class TDOauthLinkInfo;
@class TDPageBlock;
@class TDTMeUrl;
@class TDWebPageInstantView;

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (WebLinks)

#pragma mark - link routing

- (void)resolveLink:(NSString *)url
		 completion:(void (^_Nullable)(TDInternalLinkType *_Nullable link, TDError *_Nullable error))completion;

- (void)linkForInternalType:(TDInternalLinkType *)type
					 isHttp:(BOOL)isHttp
				 completion:(void (^ _Nullable)(NSString *_Nullable url, TDError *_Nullable error))completion;

- (void)publicLinkForUsername:(NSString *)username
				   completion:(void (^ _Nullable)(NSString *_Nullable url, TDError *_Nullable error))completion;

#pragma mark - external links

- (void)externalLinkInfoForUrl:(NSString *)url
					completion:(void (^ _Nullable)(TDLoginUrlInfo *_Nullable info, TDError *_Nullable error))completion;

- (void)externalLinkForUrl:(NSString *)url
		  allowWriteAccess:(BOOL)allowWriteAccess
				completion:(void (^ _Nullable)(NSString *_Nullable url, TDError *_Nullable error))completion;

- (void)loginUrlInfoForButton:(int64_t)buttonId
					inMessage:(int64_t)messageId
					   inChat:(int64_t)chatId
				   completion:(void (^ _Nullable)(TDLoginUrlInfo *_Nullable info, TDError *_Nullable error))completion;

- (void)loginUrlForButton:(int64_t)buttonId
				inMessage:(int64_t)messageId
				   inChat:(int64_t)chatId
		 allowWriteAccess:(BOOL)allowWriteAccess
			   completion:(void (^ _Nullable)(NSString *_Nullable url, TDError *_Nullable error))completion;

- (void)deepLinkInfoForUrl:(NSString *)url
				completion:(void (^ _Nullable)(NSString *_Nullable text, BOOL needsUpdate, TDError *_Nullable error))completion;

#pragma mark - third-party login (oauth)

- (void)oauthLinkInfoForUrl:(NSString *)url
				 completion:(void (^ _Nullable)(TDOauthLinkInfo *_Nullable info, TDError *_Nullable error))completion;

- (void)checkOauthMatchCode:(NSString *)matchCode
					 forUrl:(NSString *)url
				 completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)acceptOauthRequestForUrl:(NSString *)url
					   matchCode:(NSString *)matchCode
				allowWriteAccess:(BOOL)allowWriteAccess
		  allowPhoneNumberAccess:(BOOL)allowPhoneNumberAccess
					  completion:(void (^ _Nullable)(NSString *_Nullable openUrl, TDError *_Nullable error))completion;

- (void)declineOauthRequestForUrl:(NSString *)url;

#pragma mark - link previews

- (void)linkPreviewForText:(NSString *)text
			   withOptions:(nullable TDLinkPreviewOptions *)options
				completion:(void (^ _Nullable)(NSDictionary *_Nullable preview, TDError *_Nullable error))completion;

+ (TDLinkPreviewOptions *)linkPreviewOptionsDisabled:(BOOL)disabled
												 url:(NSString *)url
									 forceSmallMedia:(BOOL)forceSmall
									 forceLargeMedia:(BOOL)forceLarge
									   showAboveText:(BOOL)showAboveText;

#pragma mark - instant view

- (void)instantViewForUrl:(NSString *)url
			   completion:(void (^ _Nullable)(TDWebPageInstantView *_Nullable view, TDError *_Nullable error))completion;

- (void)instantViewForUrl:(NSString *)url
				onlyLocal:(BOOL)onlyLocal
			   completion:(void (^ _Nullable)(TDWebPageInstantView *_Nullable view, TDError *_Nullable error))completion;

#pragma mark - rich messages

- (void)fullRichMessageForMessage:(int64_t)messageId
						   inChat:(int64_t)chatId
					   completion:(void (^ _Nullable)(NSArray<TDPageBlock *> *_Nullable blocks, BOOL isRtl, TDError *_Nullable error))completion;

#pragma mark - misc t.me

- (void)recentlyVisitedTMeUrlsWithReferrer:(NSString *)referrer
								completion:(void (^ _Nullable)(NSArray<TDTMeUrl *> *_Nullable urls, TDError *_Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
