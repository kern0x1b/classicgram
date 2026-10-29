#import "TGFlattenFiles.h"
#import "TGBase64.h"
#import "TDLib.h"
#import "TGFlattenValues.h"

static NSDictionary *TGFilesDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSString *TGFilesString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

NSData *TGFilesDataFromBase64(id value) {
	return TGBase64Decode(value);
}

TDPhotoSize *TGBestPhotoSizeForWidthScale(NSArray<TDPhotoSize *> *sizes, CGFloat width, CGFloat scale) {
	if (scale <= 0)
		scale = 1;
	CGFloat wanted = width * scale;
	TDPhotoSize *best = nil;
	TDPhotoSize *largest = nil;
	for (TDPhotoSize *size in sizes) {
		if (!size.photo)
			continue;
		if (!largest || size.width > largest.width)
			largest = size;
		if (size.width >= wanted && (!best || size.width < best.width))
			best = size;
	}
	return best ?: largest;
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
