#import <Foundation/Foundation.h>

#import "TDNetworkType.h"

@class TDOptionValue;
@class TDProxy;
@class TDProxyType;

NS_ASSUME_NONNULL_BEGIN

TDNetworkType *TGNetworkTypeForKind(TDNetworkTypeKind kind);
TDOptionValue *TGNetworkOptionBoolean(BOOL value);
TDOptionValue *TGNetworkOptionInteger(int64_t value);
NSNumber *_Nullable TGNetworkOptionNumber(TDOptionValue *_Nullable value);
TDProxy *TGNetworkProxyForForm(NSString *server, NSInteger port, NSString *kind, NSString *_Nullable secret,
	NSString *_Nullable username, NSString *_Nullable password);
NSString *TGNetworkProxyKind(TDProxyType *_Nullable type);
NSString *TGNetworkProxySecret(TDProxyType *_Nullable type);
NSString *TGNetworkProxyUsername(TDProxyType *_Nullable type);
NSString *TGNetworkProxyPassword(TDProxyType *_Nullable type);

NS_ASSUME_NONNULL_END
