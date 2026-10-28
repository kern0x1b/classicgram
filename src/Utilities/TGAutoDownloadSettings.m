#import "TGAutoDownloadSettings.h"
#import "TDAutoDownloadSettings.h"
#import "TDAutoDownloadSettingsPresets.h"
#import "TDError.h"
#import "TDNetworkType.h"
#import "TDNetworkTypeMobile.h"
#import "TDNetworkTypeMobileRoaming.h"
#import "TDNetworkTypeNone.h"
#import "TDNetworkTypeOther.h"
#import "TDNetworkTypeWiFi.h"

static const int32_t TGAutoDownloadMissingPresetCode = 404;

NSString *TGAutoDownloadNetworkName(TDNetworkType *type) {
	switch (type.kind) {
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

TDNetworkType *TGAutoDownloadNetworkTypeNamed(NSString *name) {
	if ([name isEqualToString:@"wifi"])
		return [[TDNetworkTypeWiFi alloc] init];
	if ([name isEqualToString:@"mobile"])
		return [[TDNetworkTypeMobile alloc] init];
	if ([name isEqualToString:@"roaming"])
		return [[TDNetworkTypeMobileRoaming alloc] init];
	if ([name isEqualToString:@"other"])
		return [[TDNetworkTypeOther alloc] init];
	if ([name isEqualToString:@"none"])
		return [[TDNetworkTypeNone alloc] init];
	return nil;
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
	TDAutoDownloadSettings *settings = [TDAutoDownloadSettings objectWithJSON:stored];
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
