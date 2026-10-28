#import "TGFlattenFiles.h"
#import "TGBase64.h"
#import "TDLib.h"
#import "TGFlattenValues.h"

static NSArray *TGFilesArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : nil;
}

static NSDictionary *TGFilesDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSString *TGFilesString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

NSData *TGFilesDataFromBase64(id value) {
	return TGBase64Decode(value);
}

NSDictionary *TGFileInfo(NSDictionary *file) {
	if (![file isKindOfClass:NSDictionary.class] || !TGFlattenDictOf(file)[@"id"])
		return nil;
	NSDictionary *local = TGFilesDict(TGFlattenDictOf(file)[@"local"]) ?: @{};
	NSDictionary *remote = TGFilesDict(TGFlattenDictOf(file)[@"remote"]) ?: @{};
	id expectedSize = TGFlattenDictOf(file)[@"expected_size"] ?: (TGFlattenDictOf(file)[@"size"] ?: @0);
	return @{
		@"id" : TGFlattenDictOf(file)[@"id"] ?: @0,
		@"size" : TGFlattenDictOf(file)[@"size"] ?: @0,
		@"expectedSize" : expectedSize,
		@"path" : TGFilesString(TGFlattenDictOf(local)[@"path"]),
		@"downloadedSize" : TGFlattenDictOf(local)[@"downloaded_size"] ?: @0,
		@"prefixSize" : TGFlattenDictOf(local)[@"downloaded_prefix_size"] ?: @0,
		@"downloadOffset" : TGFlattenDictOf(local)[@"download_offset"] ?: @0,
		@"canBeDownloaded" : TGFlattenDictOf(local)[@"can_be_downloaded"] ?: @NO,
		@"canBeDeleted" : TGFlattenDictOf(local)[@"can_be_deleted"] ?: @NO,
		@"isDownloading" : TGFlattenDictOf(local)[@"is_downloading_active"] ?: @NO,
		@"isDownloaded" : TGFlattenDictOf(local)[@"is_downloading_completed"] ?: @NO,
		@"isUploading" : TGFlattenDictOf(remote)[@"is_uploading_active"] ?: @NO,
		@"isUploaded" : TGFlattenDictOf(remote)[@"is_uploading_completed"] ?: @NO,
		@"uploadedSize" : TGFlattenDictOf(remote)[@"uploaded_size"] ?: @0,
		@"remoteId" : TGFilesString(TGFlattenDictOf(remote)[@"id"]),
		@"uniqueId" : TGFilesString(TGFlattenDictOf(remote)[@"unique_id"]),
	};
}

NSDictionary *TGBestPhotoSizeInSizesForWidthScale(NSArray *sizes, CGFloat width, CGFloat scale) {
	NSArray *list = TGFilesArray(sizes);
	if (![TGFlattenCollectionOf(list) count])
		return nil;
	if (scale <= 0)
		scale = 1;
	CGFloat wanted = width * scale;

	NSDictionary *best = nil;
	NSInteger bestWidth = 0;
	NSDictionary *largest = nil;
	NSInteger largestWidth = -1;

	for (NSDictionary *size in TGFlattenCollectionOf(list)) {
		if (![size isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *file = TGFilesDict(TGFlattenDictOf(size)[@"photo"]);
		if (!file)
			continue;
		NSInteger sizeWidth = TGFlattenInteger(TGFlattenDictOf(size)[@"width"]);
		if (sizeWidth > largestWidth) {
			largestWidth = sizeWidth;
			largest = size;
		}
		if (sizeWidth >= wanted && (!best || sizeWidth < bestWidth)) {
			best = size;
			bestWidth = sizeWidth;
		}
	}

	NSDictionary *chosen = best ?: largest;
	if (!chosen)
		return nil;
	NSDictionary *file = TGFilesDict(TGFlattenDictOf(chosen)[@"photo"]) ?: @{};
	NSDictionary *local = TGFilesDict(TGFlattenDictOf(file)[@"local"]) ?: @{};
	NSDictionary *remote = TGFilesDict(TGFlattenDictOf(file)[@"remote"]) ?: @{};
	return @{
		@"fileId" : TGFlattenDictOf(file)[@"id"] ?: @0,
		@"uniqueId" : TGFilesString(TGFlattenDictOf(remote)[@"unique_id"]),
		@"width" : TGFlattenDictOf(chosen)[@"width"] ?: @0,
		@"height" : TGFlattenDictOf(chosen)[@"height"] ?: @0,
		@"type" : TGFilesString(TGFlattenDictOf(chosen)[@"type"]),
		@"path" : TGFilesString(TGFlattenDictOf(local)[@"path"]),
		@"isDownloaded" : TGFlattenDictOf(local)[@"is_downloading_completed"] ?: @NO,
	};
}

NSDictionary *TGDecodableThumbnail(NSDictionary *thumbnail) {
	NSDictionary *thumb = TGFilesDict(thumbnail);
	if (!thumb)
		return nil;
	NSString *format = TGFlattenStringOf(TGFlattenDictOf(TGFilesDict(TGFlattenDictOf(thumb)[@"format"]))[@"@type"]);
	if (TDThumbnailFormatKindForTypeName(format) != TDThumbnailFormatKindThumbnailFormatJpeg &&
		TDThumbnailFormatKindForTypeName(format) != TDThumbnailFormatKindThumbnailFormatPng)
		return nil;

	NSDictionary *file = TGFilesDict(TGFlattenDictOf(thumb)[@"file"]);
	if (!file)
		return nil;
	NSDictionary *local = TGFilesDict(TGFlattenDictOf(file)[@"local"]) ?: @{};
	NSDictionary *remote = TGFilesDict(TGFlattenDictOf(file)[@"remote"]) ?: @{};
	return @{
		@"fileId" : TGFlattenDictOf(file)[@"id"] ?: @0,
		@"uniqueId" : TGFilesString(TGFlattenDictOf(remote)[@"unique_id"]),
		@"width" : TGFlattenDictOf(thumb)[@"width"] ?: @0,
		@"height" : TGFlattenDictOf(thumb)[@"height"] ?: @0,
		@"type" : format ?: @"",
		@"path" : TGFilesString(TGFlattenDictOf(local)[@"path"]),
		@"isDownloaded" : TGFlattenDictOf(local)[@"is_downloading_completed"] ?: @NO,
	};
}
