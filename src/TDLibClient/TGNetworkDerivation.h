#import <Foundation/Foundation.h>
#import "TDProxyType.h"

#import "TDNetworkType.h"

@class TDOptionValue;
@class TDProxy;

NS_ASSUME_NONNULL_BEGIN

TDNetworkType *TGNetworkTypeForKind(TDNetworkTypeKind kind);
TDOptionValue *TGNetworkOptionBoolean(BOOL value);
TDOptionValue *TGNetworkOptionInteger(int64_t value);
NSNumber *_Nullable TGNetworkOptionNumber(TDOptionValue *_Nullable value);
TDProxy *TGNetworkProxyForForm(NSString *server, NSInteger port, TDProxyTypeKind kind, NSString *_Nullable secret,
	NSString *_Nullable username, NSString *_Nullable password);
TDProxyTypeKind TGNetworkProxyKind(TDProxyType *_Nullable type);
NSString *TGNetworkProxySecret(TDProxyType *_Nullable type);
NSString *TGNetworkProxyUsername(TDProxyType *_Nullable type);
NSString *TGNetworkProxyPassword(TDProxyType *_Nullable type);

NS_ASSUME_NONNULL_END
