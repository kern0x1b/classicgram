#import "TGFlattenStorage.h"
#import "TGFlattenValues.h"
#import "TDNetworkType.h"

static NSDictionary *TGFSDict(id value) {
	if (![value isKindOfClass:[NSDictionary class]])
		return nil;
	return value;
}

static NSArray *TGFSArray(id value) {
	if (![value isKindOfClass:[NSArray class]])
		return [NSArray array];
	return value;
}

NSString *TGStorageNetworkTypeName(NSString *type) {
	NSString *lower = [(type ?: @"") lowercaseString];
	if ([TGFlattenStringOf(lower) isEqualToString:@"wifi"])
		return @"networkTypeWiFi";
	if ([TGFlattenStringOf(lower) isEqualToString:@"mobile"] || [TGFlattenStringOf(lower) isEqualToString:@"cellular"])
		return @"networkTypeMobile";
	if ([TGFlattenStringOf(lower) isEqualToString:@"roaming"])
		return @"networkTypeMobileRoaming";
	if ([TGFlattenStringOf(lower) isEqualToString:@"none"])
		return @"networkTypeNone";
	return @"networkTypeOther";
}

NSString *TGStorageNetworkShortName(NSString *tdName) {
	if (TDNetworkTypeKindForTypeName(tdName) == TDNetworkTypeKindNetworkTypeWiFi)
		return @"wifi";
	if (TDNetworkTypeKindForTypeName(tdName) == TDNetworkTypeKindNetworkTypeMobile)
		return @"mobile";
	if (TDNetworkTypeKindForTypeName(tdName) == TDNetworkTypeKindNetworkTypeMobileRoaming)
		return @"roaming";
	if (TDNetworkTypeKindForTypeName(tdName) == TDNetworkTypeKindNetworkTypeNone)
		return @"none";
	return @"other";
}

long long TGStorageFreedBytes(NSDictionary *stats) {
	long long freed = 0;
	for (id chatEntry in TGFlattenCollectionOf(TGFSArray(TGFlattenDictOf(stats)[@"by_chat"]))) {
		NSDictionary *byChat = TGFSDict(chatEntry);
		if (!byChat)
			continue;
		for (id typeEntry in TGFlattenCollectionOf(TGFSArray(TGFlattenDictOf(byChat)[@"by_file_type"]))) {
			NSDictionary *byType = TGFSDict(typeEntry);
			if (byType)
				freed += TGFlattenLongLong(TGFlattenDictOf(byType)[@"size"]);
		}
	}
	return freed;
}

NSDictionary *TGStorageNormalizedAutoDownload(NSDictionary *values) {
	NSDictionary *source = TGFSDict(values) ?: [NSDictionary dictionary];
	return @{
		@"enabled" : TGFlattenDictOf(source)[@"enabled"] ?: @NO,
		@"maxPhotoSize" : TGFlattenDictOf(source)[@"maxPhotoSize"] ?: @(1024 * 1024),
		@"maxVideoSize" : TGFlattenDictOf(source)[@"maxVideoSize"] ?: @0,
		@"maxOtherSize" : TGFlattenDictOf(source)[@"maxOtherSize"] ?: @0,
		@"videoUploadBitrate" : TGFlattenDictOf(source)[@"videoUploadBitrate"] ?: @0,
		@"preloadLargeVideos" : TGFlattenDictOf(source)[@"preloadLargeVideos"] ?: @NO,
		@"preloadNextAudio" : TGFlattenDictOf(source)[@"preloadNextAudio"] ?: @NO,
		@"preloadStories" : TGFlattenDictOf(source)[@"preloadStories"] ?: @NO,
		@"useLessDataForCalls" : TGFlattenDictOf(source)[@"useLessDataForCalls"] ?: @YES,
	};
}

NSDictionary *TGStorageAutoDownloadFromPreset(NSDictionary *preset) {
	NSDictionary *source = TGFSDict(preset) ?: [NSDictionary dictionary];
	return @{
		@"enabled" : TGFlattenDictOf(source)[@"is_auto_download_enabled"] ?: @NO,
		@"maxPhotoSize" : TGFlattenDictOf(source)[@"max_photo_file_size"] ?: @0,
		@"maxVideoSize" : TGFlattenDictOf(source)[@"max_video_file_size"] ?: @0,
		@"maxOtherSize" : TGFlattenDictOf(source)[@"max_other_file_size"] ?: @0,
		@"videoUploadBitrate" : TGFlattenDictOf(source)[@"video_upload_bitrate"] ?: @0,
		@"preloadLargeVideos" : TGFlattenDictOf(source)[@"preload_large_videos"] ?: @NO,
		@"preloadNextAudio" : TGFlattenDictOf(source)[@"preload_next_audio"] ?: @NO,
		@"preloadStories" : TGFlattenDictOf(source)[@"preload_stories"] ?: @NO,
		@"useLessDataForCalls" : TGFlattenDictOf(source)[@"use_less_data_for_calls"] ?: @YES,
	};
}
