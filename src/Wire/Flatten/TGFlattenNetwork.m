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
	switch (TDProxyTypeKindForTypeName(typeName)) {
		case TDProxyTypeKindProxyTypeHttp:
			kind = @"http";
			break;
		case TDProxyTypeKindProxyTypeMtproto:
			kind = @"mtproto";
			break;
		case TDProxyTypeKindUnknown:
		case TDProxyTypeKindProxyTypeSocks5:
			break;
	}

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

NSDictionary *TGNetSettingsDict(NSDictionary *settings) {
	NSDictionary *safe = TGFNDict(settings);
	if (!safe)
		return nil;
	return @{
		@"enabled" : TGFNBool(TGFlattenDictOf(safe)[@"is_auto_download_enabled"]),
		@"maxPhotoSize" : TGFNNumber(TGFlattenDictOf(safe)[@"max_photo_file_size"]),
		@"maxVideoSize" : TGFNNumber(TGFlattenDictOf(safe)[@"max_video_file_size"]),
		@"maxOtherSize" : TGFNNumber(TGFlattenDictOf(safe)[@"max_other_file_size"]),
		@"videoUploadBitrate" : TGFNNumber(TGFlattenDictOf(safe)[@"video_upload_bitrate"]),
		@"preloadLargeVideos" : TGFNBool(TGFlattenDictOf(safe)[@"preload_large_videos"]),
		@"preloadNextAudio" : TGFNBool(TGFlattenDictOf(safe)[@"preload_next_audio"]),
		@"preloadStories" : TGFNBool(TGFlattenDictOf(safe)[@"preload_stories"]),
		@"useLessDataForCalls" : TGFNBool(TGFlattenDictOf(safe)[@"use_less_data_for_calls"]),
	};
}

NSDictionary *TGNetSettingsObject(NSDictionary *settings) {
	NSDictionary *safe = TGFNDict(settings);
	if (!safe)
		safe = [NSDictionary dictionary];
	return @{
		@"@type" : @"autoDownloadSettings",
		@"is_auto_download_enabled" : TGFNBool(TGFlattenDictOf(safe)[@"enabled"]),
		@"max_photo_file_size" : TGFNNumber(TGFlattenDictOf(safe)[@"maxPhotoSize"]),
		@"max_video_file_size" : TGFNNumber(TGFlattenDictOf(safe)[@"maxVideoSize"]),
		@"max_other_file_size" : TGFNNumber(TGFlattenDictOf(safe)[@"maxOtherSize"]),
		@"video_upload_bitrate" : TGFNNumber(TGFlattenDictOf(safe)[@"videoUploadBitrate"]),
		@"preload_large_videos" : TGFNBool(TGFlattenDictOf(safe)[@"preloadLargeVideos"]),
		@"preload_next_audio" : TGFNBool(TGFlattenDictOf(safe)[@"preloadNextAudio"]),
		@"preload_stories" : TGFNBool(TGFlattenDictOf(safe)[@"preloadStories"]),
		@"use_less_data_for_calls" : TGFNBool(TGFlattenDictOf(safe)[@"useLessDataForCalls"]),
	};
}
