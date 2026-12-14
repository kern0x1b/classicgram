#import "TGNetworkDerivation.h"
#import "TDLib.h"

TDNetworkType *TGNetworkTypeForKind(TDNetworkTypeKind kind) {
	switch (kind) {
		case TDNetworkTypeKindNetworkTypeNone:
			return [[TDNetworkTypeNone alloc] init];
		case TDNetworkTypeKindNetworkTypeMobile:
			return [[TDNetworkTypeMobile alloc] init];
		case TDNetworkTypeKindNetworkTypeMobileRoaming:
			return [[TDNetworkTypeMobileRoaming alloc] init];
		case TDNetworkTypeKindNetworkTypeWiFi:
			return [[TDNetworkTypeWiFi alloc] init];
		case TDNetworkTypeKindNetworkTypeOther:
		case TDNetworkTypeKindUnknown:
			return [[TDNetworkTypeOther alloc] init];
	}
	return [[TDNetworkTypeOther alloc] init];
}

TDOptionValue *TGNetworkOptionBoolean(BOOL value) {
	return [[TDOptionValueBoolean alloc] initWithValue:value];
}

TDOptionValue *TGNetworkOptionInteger(int64_t value) {
	return [[TDOptionValueInteger alloc] initWithValue:value];
}

NSNumber *TGNetworkOptionNumber(TDOptionValue *value) {
	switch (value.kind) {
		case TDOptionValueKindOptionValueBoolean:
			return @(((TDOptionValueBoolean *)value).value);
		case TDOptionValueKindOptionValueInteger:
			return @(((TDOptionValueInteger *)value).value);
		case TDOptionValueKindOptionValueEmpty:
		case TDOptionValueKindOptionValueString:
		case TDOptionValueKindUnknown:
			return nil;
	}
}

TDProxy *TGNetworkProxyForForm(NSString *server, NSInteger port, NSString *kind, NSString *secret,
	NSString *username, NSString *password) {
	NSString *text = username ?: @"";
	NSString *pass = password ?: @"";
	TDProxyType *type = nil;
	if ([kind isEqualToString:@"mtproto"])
		type = [[TDProxyTypeMtproto alloc] initWithSecret:secret ?: @""];
	else if ([kind isEqualToString:@"http"])
		type = [[TDProxyTypeHttp alloc] initWithUsername:text password:pass httpOnly:NO];
	else
		type = [[TDProxyTypeSocks5 alloc] initWithUsername:text password:pass];
	return [[TDProxy alloc] initWithServer:server ?: @"" port:(int32_t)port type:type];
}

NSString *TGNetworkProxyKind(TDProxyType *type) {
	switch (type.kind) {
		case TDProxyTypeKindProxyTypeMtproto:
			return @"mtproto";
		case TDProxyTypeKindProxyTypeHttp:
			return @"http";
		case TDProxyTypeKindProxyTypeSocks5:
			return @"socks5";
		case TDProxyTypeKindProxyTypeWeb:
		case TDProxyTypeKindUnknown:
			return @"unsupported";
	}
}

NSString *TGNetworkProxySecret(TDProxyType *type) {
	if (type.kind == TDProxyTypeKindProxyTypeMtproto)
		return ((TDProxyTypeMtproto *)type).secret;
	return @"";
}

NSString *TGNetworkProxyUsername(TDProxyType *type) {
	switch (type.kind) {
		case TDProxyTypeKindProxyTypeSocks5:
			return ((TDProxyTypeSocks5 *)type).username;
		case TDProxyTypeKindProxyTypeHttp:
			return ((TDProxyTypeHttp *)type).username;
		case TDProxyTypeKindProxyTypeMtproto:
		case TDProxyTypeKindProxyTypeWeb:
		case TDProxyTypeKindUnknown:
			return @"";
	}
}

NSString *TGNetworkProxyPassword(TDProxyType *type) {
	switch (type.kind) {
		case TDProxyTypeKindProxyTypeSocks5:
			return ((TDProxyTypeSocks5 *)type).password;
		case TDProxyTypeKindProxyTypeHttp:
			return ((TDProxyTypeHttp *)type).password;
		case TDProxyTypeKindProxyTypeMtproto:
		case TDProxyTypeKindProxyTypeWeb:
		case TDProxyTypeKindUnknown:
			return @"";
	}
}
