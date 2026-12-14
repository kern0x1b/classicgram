#import "TGAutoDownloadSettings.h"
#import "TDLib.h"

static const int32_t TGAutoDownloadMissingPresetCode = 404;

NSString *TGAutoDownloadNetworkNameForKind(TDNetworkTypeKind kind) {
	switch (kind) {
		case TDNetworkTypeKindNetworkTypeWiFi:
			return @"wifi";
		case TDNetworkTypeKindNetworkTypeMobile:
			return @"mobile";
		case TDNetworkTypeKindNetworkTypeMobileRoaming:
			return @"roaming";
		case TDNetworkTypeKindNetworkTypeOther:
			return @"other";
		case TDNetworkTypeKindNetworkTypeNone:
			return @"none";
		case TDNetworkTypeKindUnknown:
			return nil;
	}
	return nil;
}

NSString *TGAutoDownloadNetworkName(TDNetworkType *type) {
	return type ? TGAutoDownloadNetworkNameForKind(type.kind) : nil;
}

TDNetworkType *TGAutoDownloadNetworkType(TDNetworkTypeKind kind) {
	switch (kind) {
		case TDNetworkTypeKindNetworkTypeWiFi:
			return [[TDNetworkTypeWiFi alloc] init];
		case TDNetworkTypeKindNetworkTypeMobile:
			return [[TDNetworkTypeMobile alloc] init];
		case TDNetworkTypeKindNetworkTypeMobileRoaming:
			return [[TDNetworkTypeMobileRoaming alloc] init];
		case TDNetworkTypeKindNetworkTypeOther:
			return [[TDNetworkTypeOther alloc] init];
		case TDNetworkTypeKindNetworkTypeNone:
			return [[TDNetworkTypeNone alloc] init];
		case TDNetworkTypeKindUnknown:
			return nil;
	}
	return nil;
}

TDNetworkTypeKind TGAutoDownloadNetworkKindNamed(NSString *name) {
	static const TDNetworkTypeKind kinds[] = {
		TDNetworkTypeKindNetworkTypeWiFi,
		TDNetworkTypeKindNetworkTypeMobile,
		TDNetworkTypeKindNetworkTypeMobileRoaming,
		TDNetworkTypeKindNetworkTypeOther,
		TDNetworkTypeKindNetworkTypeNone,
	};
	for (size_t i = 0; i < sizeof(kinds) / sizeof(kinds[0]); i++) {
		if ([TGAutoDownloadNetworkNameForKind(kinds[i]) isEqualToString:name])
			return kinds[i];
	}
	return TDNetworkTypeKindUnknown;
}

TDNetworkType *TGAutoDownloadNetworkTypeNamed(NSString *name) {
	return TGAutoDownloadNetworkType(TGAutoDownloadNetworkKindNamed(name));
}

TDAutoDownloadSettings *TGAutoDownloadPresetNamed(TDAutoDownloadSettingsPresets *presets, NSString *name) {
	if ([name isEqualToString:@"low"])
		return presets.low;
	if ([name isEqualToString:@"medium"])
		return presets.medium;
	if ([name isEqualToString:@"high"])
		return presets.high;
	return nil;
}

TDError *TGAutoDownloadMissingPresetError(NSString *name) {
	NSString *message = [NSString stringWithFormat:@"auto-download preset %@ is missing from TDLib", name];
	return [[TDError alloc] initWithCode:TGAutoDownloadMissingPresetCode message:message];
}

TDAutoDownloadSettings *TGAutoDownloadSettingsFromLegacyMirror(NSDictionary *legacy) {
	NSNumber *enabled = legacy[@"enabled"];
	NSNumber *maxPhotoSize = legacy[@"maxPhotoSize"];
	NSNumber *maxVideoSize = legacy[@"maxVideoSize"];
	NSNumber *maxOtherSize = legacy[@"maxOtherSize"];
	NSNumber *videoUploadBitrate = legacy[@"videoUploadBitrate"];
	NSNumber *preloadLargeVideos = legacy[@"preloadLargeVideos"];
	NSNumber *preloadNextAudio = legacy[@"preloadNextAudio"];
	NSNumber *preloadStories = legacy[@"preloadStories"];
	NSNumber *useLessDataForCalls = legacy[@"useLessDataForCalls"];
	if (!enabled || !maxPhotoSize || !maxVideoSize || !maxOtherSize || !videoUploadBitrate ||
		!preloadLargeVideos || !preloadNextAudio || !preloadStories || !useLessDataForCalls)
		return nil;
	return [[TDAutoDownloadSettings alloc] initWithIsAutoDownloadEnabled:enabled.boolValue
		maxPhotoFileSize:(int32_t)maxPhotoSize.longLongValue
		maxVideoFileSize:maxVideoSize.longLongValue
		maxOtherFileSize:maxOtherSize.longLongValue
		videoUploadBitrate:(int32_t)videoUploadBitrate.longLongValue
		preloadLargeVideos:preloadLargeVideos.boolValue
		preloadNextAudio:preloadNextAudio.boolValue
		preloadStories:preloadStories.boolValue
		useLessDataForCalls:useLessDataForCalls.boolValue];
}

TDAutoDownloadSettings *TGAutoDownloadSettingsFromStored(NSDictionary *stored) {
	TDError *probeError = nil;
	TDAutoDownloadSettings *settings = [TDAutoDownloadSettings objectWithJSON:stored error:&probeError];
	if (settings)
		return settings;
	return TGAutoDownloadSettingsFromLegacyMirror(stored);
}

NSDictionary *TGAutoDownloadMirrorAfterLegacyMigration(NSDictionary *stored, NSDictionary *legacy) {
	NSMutableDictionary *mirror = [NSMutableDictionary dictionary];
	if (stored)
		[mirror addEntriesFromDictionary:stored];
	for (NSString *name in legacy) {
		if (mirror[name])
			continue;
		TDAutoDownloadSettings *settings = TGAutoDownloadSettingsFromLegacyMirror(legacy[name]);
		if (settings)
			mirror[name] = [settings jsonRepresentation];
	}
	return mirror;
}
