#import <Foundation/Foundation.h>

@class TDDeepLinkInfo;
@class TDInternalLinkType;
@class TDLoginUrlInfo;
@class TDOauthLinkInfo;

NS_ASSUME_NONNULL_BEGIN

BOOL TGWebLinkTypeSupported(TDInternalLinkType *_Nullable type);
NSString *_Nullable TGWebLinkDeepLinkText(TDDeepLinkInfo *_Nullable info);
BOOL TGWebLinkDeepLinkNeedsUpdate(TDDeepLinkInfo *_Nullable info);

NS_ASSUME_NONNULL_END
