#import <Foundation/Foundation.h>

@class TDDeepLinkInfo;
@class TDInternalLinkType;
@class TDLinkPreview;
@class TDLoginUrlInfo;
@class TDOauthLinkInfo;
@class TDTMeUrl;

NS_ASSUME_NONNULL_BEGIN

NSDictionary *_Nullable TGWebLinkInternalInfo(TDInternalLinkType *_Nullable type, NSString *_Nullable original);
NSDictionary *_Nullable TGWebLinkLoginUrlInfo(TDLoginUrlInfo *_Nullable info);
NSDictionary *_Nullable TGWebLinkOauthInfo(TDOauthLinkInfo *_Nullable info);
NSString *_Nullable TGWebLinkDeepLinkText(TDDeepLinkInfo *_Nullable info);
BOOL TGWebLinkDeepLinkNeedsUpdate(TDDeepLinkInfo *_Nullable info);
NSArray *TGWebLinkTMeUrls(NSArray<TDTMeUrl *> *_Nullable urls);
NSDictionary *_Nullable TGWebLinkPreview(TDLinkPreview *_Nullable preview);

NS_ASSUME_NONNULL_END
