#import "TGFlattenNetwork.h"
#import "TGFlattenValues.h"
#import "TDProxyType.h"

static NSString *TGFNString(id value) {
	if (![value isKindOfClass:[NSString class]])
		return @"";
	return value;
}

static NSNumber *TGFNNumber(id value) {
	if (![value isKindOfClass:[NSNumber class]])
		return @0;
	return value;
}

static NSNumber *TGFNBool(id value) {
	if (![value isKindOfClass:[NSNumber class]])
		return @NO;
	return TGFlattenBool(value) ? @YES : @NO;
}

static NSDictionary *TGFNDict(id value) {
	if (![value isKindOfClass:[NSDictionary class]])
		return nil;
	return value;
}

NSString *TGNetNetworkTypeName(NSString *kind) {
	NSString *name = [TGFNString(kind) lowercaseString];
	if ([TGFlattenStringOf(name) isEqualToString:@"none"])
		return @"networkTypeNone";
	if ([TGFlattenStringOf(name) isEqualToString:@"mobile"])
		return @"networkTypeMobile";
	if ([TGFlattenStringOf(name) isEqualToString:@"mobileroaming"] || [TGFlattenStringOf(name) isEqualToString:@"roaming"])
		return @"networkTypeMobileRoaming";
	if ([TGFlattenStringOf(name) isEqualToString:@"wifi"])
		return @"networkTypeWiFi";
	return @"networkTypeOther";
}

NSDictionary *TGNetProxyTypeObject(NSDictionary *proxy) {
	NSString *kind = [TGFNString(TGFlattenDictOf(proxy)[@"type"]) lowercaseString];
	if ([TGFlattenStringOf(kind) isEqualToString:@"mtproto"]) {
		return @{@"@type" : @"proxyTypeMtproto",
			@"secret" : TGFNString(TGFlattenDictOf(proxy)[@"secret"])};
	}
	if ([TGFlattenStringOf(kind) isEqualToString:@"http"]) {
		return @{@"@type" : @"proxyTypeHttp",
			@"username" : TGFNString(TGFlattenDictOf(proxy)[@"username"]),
			@"password" : TGFNString(TGFlattenDictOf(proxy)[@"password"]),
			@"http_only" : TGFNBool(TGFlattenDictOf(proxy)[@"httpOnly"])};
	}
	return @{@"@type" : @"proxyTypeSocks5",
		@"username" : TGFNString(TGFlattenDictOf(proxy)[@"username"]),
		@"password" : TGFNString(TGFlattenDictOf(proxy)[@"password"])};
}

NSDictionary *TGNetProxyDict(NSDictionary *proxy, NSDictionary *added) {
	NSDictionary *inner = TGFNDict(proxy);
	if (!inner)
		return nil;
	NSDictionary *type = TGFNDict(TGFlattenDictOf(inner)[@"type"]);
	NSString *typeName = TGFNString(TGFlattenDictOf(type)[@"@type"]);
	NSString *kind = @"socks5";
	TDProxyTypeKind proxyKind = TDProxyTypeKindForTypeName(typeName);
	if (proxyKind == TDProxyTypeKindProxyTypeHttp)
		kind = @"http";
	else if (proxyKind == TDProxyTypeKindProxyTypeMtproto)
		kind = @"mtproto";

	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	[out setObject:TGFNString(TGFlattenDictOf(inner)[@"server"]) forKey:@"server"];
	[out setObject:TGFNNumber(TGFlattenDictOf(inner)[@"port"]) forKey:@"port"];
	[out setObject:kind forKey:@"type"];
	[out setObject:TGFNString(TGFlattenDictOf(type)[@"username"]) forKey:@"username"];
	[out setObject:TGFNString(TGFlattenDictOf(type)[@"password"]) forKey:@"password"];
	[out setObject:TGFNString(TGFlattenDictOf(type)[@"secret"]) forKey:@"secret"];
	[out setObject:TGFNBool(TGFlattenDictOf(type)[@"http_only"]) forKey:@"httpOnly"];
	if (added) {
		[out setObject:TGFNNumber(TGFlattenDictOf(added)[@"id"]) forKey:@"id"];
		[out setObject:TGFNBool(TGFlattenDictOf(added)[@"is_enabled"]) forKey:@"isEnabled"];
		[out setObject:TGFNString(TGFlattenDictOf(added)[@"comment"]) forKey:@"comment"];
		[out setObject:TGFNNumber(TGFlattenDictOf(added)[@"last_used_date"]) forKey:@"lastUsedDate"];
	}
	return out;
}

NSDictionary *TGNetAddedProxyDict(NSDictionary *added) {
	NSDictionary *safe = TGFNDict(added);
	if (!safe)
		return nil;
	return TGNetProxyDict(TGFNDict(TGFlattenDictOf(safe)[@"proxy"]), safe);
}

