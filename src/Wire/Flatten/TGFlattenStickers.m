#import "TGFlattenStickers.h"
#import "TGFlattenValues.h"
#import "TDStickerFormat.h"
#import "TDStickerFullType.h"
#import "TDStickerType.h"

static NSArray *TGStickerArray(id value) {
	return [value isKindOfClass:[NSArray class]] ? value : nil;
}

static NSDictionary *TGStickerDict(id value) {
	return [value isKindOfClass:[NSDictionary class]] ? value : nil;
}

static NSString *TGStickerString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

static NSNumber *TGStickerNumber(id value) {
	if ([value isKindOfClass:[NSNumber class]])
		return value;
	if ([value isKindOfClass:[NSString class]])
		return [NSNumber numberWithLongLong:TGFlattenLongLong(value)];
	return @0;
}

static NSNumber *TGStickerDouble(id value) {
	return [value isKindOfClass:[NSNumber class]] ? value : @0;
}

static NSString *TGStickerRemoteUniqueId(NSDictionary *file) {
	return TGStickerString(TGFlattenDictOf(TGStickerDict(TGFlattenDictOf(file)[@"remote"]))[@"unique_id"]) ?: @"";
}

NSDictionary *TGFlattenSticker(id object) {
	NSDictionary *sticker = TGStickerDict(object);
	NSDictionary *stickerFile = TGStickerDict(TGFlattenDictOf(sticker)[@"sticker"]);
	NSNumber *fileId = TGFlattenDictOf(stickerFile)[@"id"];
	if (![fileId isKindOfClass:[NSNumber class]])
		return nil;

	NSString *format = TGStickerString(TGFlattenDictOf(TGStickerDict(TGFlattenDictOf(sticker)[@"format"]))[@"@type"]) ?: @"";
	NSDictionary *fullType = TGStickerDict(TGFlattenDictOf(sticker)[@"full_type"]);
	NSNumber *customEmojiId = @0;
	if (TDStickerFullTypeKindForTypeName(TGStickerString(TGFlattenDictOf(fullType)[@"@type"])) == TDStickerFullTypeKindStickerFullTypeCustomEmoji)
		customEmojiId = TGStickerNumber(TGFlattenDictOf(fullType)[@"custom_emoji_id"]);

	NSDictionary *thumbFile = TGStickerDict(TGFlattenDictOf(TGStickerDict(TGFlattenDictOf(sticker)[@"thumbnail"]))[@"file"]);
	NSNumber *thumbId = TGFlattenDictOf(thumbFile)[@"id"];
	if (![thumbId isKindOfClass:[NSNumber class]])
		thumbId = @0;

	return @{
		@"fileId" : fileId,
		@"setId" : TGStickerNumber(TGFlattenDictOf(sticker)[@"set_id"]),
		@"emoji" : TGStickerString(TGFlattenDictOf(sticker)[@"emoji"]) ?: @"",
		@"width" : TGStickerDouble(TGFlattenDictOf(sticker)[@"width"]),
		@"height" : TGStickerDouble(TGFlattenDictOf(sticker)[@"height"]),
		@"isAnimated" : @(TDStickerFormatKindForTypeName(format) == TDStickerFormatKindStickerFormatTgs),
		@"isVideo" : @(TDStickerFormatKindForTypeName(format) == TDStickerFormatKindStickerFormatWebm),
		@"thumbId" : thumbId,
		@"uniqueId" : TGStickerRemoteUniqueId(stickerFile),
		@"thumbUniqueId" : TGStickerRemoteUniqueId(thumbFile),
		@"customEmojiId" : customEmojiId,
	};
}

BOOL TGIsFlattenableSticker(id object) {
	NSDictionary *sticker = TGStickerDict(object);
	return [TGFlattenDictOf(TGStickerDict(TGFlattenDictOf(sticker)[@"sticker"]))[@"id"] isKindOfClass:[NSNumber class]];
}

NSArray *TGFlattenStickerRange(id list, NSUInteger location, NSUInteger length) {
	NSMutableArray *out = [NSMutableArray arrayWithCapacity:length];
	NSInteger index = 0;
	for (id item in TGFlattenCollectionOf(TGStickerArray(list))) {
		if (!TGIsFlattenableSticker(item))
			continue;
		if (index++ < location)
			continue;
		if ([TGFlattenCollectionOf(out) count] >= length)
			break;
		@autoreleasepool {
			NSDictionary *sticker = TGFlattenSticker(item);
			if (sticker)
				[out addObject:sticker];
		}
	}
	return out;
}

NSUInteger TGCountFlattenableStickers(id list) {
	NSInteger count = 0;
	for (id item in TGFlattenCollectionOf(TGStickerArray(list)))
		if (TGIsFlattenableSticker(item))
			count++;
	return count;
}

NSArray *TGFlattenStickers(id list) {
	NSMutableArray *out = [NSMutableArray array];
	for (id item in TGFlattenCollectionOf(TGStickerArray(list))) {
		@autoreleasepool {
			NSDictionary *sticker = TGFlattenSticker(item);
			if (sticker)
				[out addObject:sticker];
		}
	}
	return out;
}

NSDictionary *TGFlattenStickerSet(id object) {
	NSDictionary *set = TGStickerDict(object);
	if (!TGFlattenDictOf(set)[@"id"])
		return nil;

	NSDictionary *thumbFile = TGStickerDict(TGFlattenDictOf(TGStickerDict(TGFlattenDictOf(set)[@"thumbnail"]))[@"file"]);
	NSNumber *thumbId = TGFlattenDictOf(thumbFile)[@"id"];
	if (![thumbId isKindOfClass:[NSNumber class]])
		thumbId = @0;

	NSArray *stickers = TGFlattenStickers(TGFlattenDictOf(set)[@"stickers"]);
	NSArray *covers = TGFlattenStickers(TGFlattenDictOf(set)[@"covers"]);
	NSNumber *count = [TGFlattenDictOf(set)[@"size"] isKindOfClass:[NSNumber class]]
		? TGFlattenDictOf(set)[@"size"]
		: @([TGFlattenCollectionOf(stickers) count]);
	NSString *type = TGStickerString(TGFlattenDictOf(TGStickerDict(TGFlattenDictOf(set)[@"sticker_type"]))[@"@type"]) ?: @"";

	return @{
		@"id" : TGStickerNumber(TGFlattenDictOf(set)[@"id"]),
		@"title" : TGStickerString(TGFlattenDictOf(set)[@"title"]) ?: @"",
		@"name" : TGStickerString(TGFlattenDictOf(set)[@"name"]) ?: @"",
		@"count" : count,
		@"installed" : @(TGFlattenBool(TGFlattenDictOf(set)[@"is_installed"])),
		@"archived" : @(TGFlattenBool(TGFlattenDictOf(set)[@"is_archived"])),
		@"official" : @(TGFlattenBool(TGFlattenDictOf(set)[@"is_official"])),
		@"viewed" : @(TGFlattenBool(TGFlattenDictOf(set)[@"is_viewed"])),
		@"owned" : @(TGFlattenBool(TGFlattenDictOf(set)[@"is_owned"])),
		@"isEmoji" : @(TDStickerTypeKindForTypeName(type) == TDStickerTypeKindStickerTypeCustomEmoji),
		@"isMask" : @(TDStickerTypeKindForTypeName(type) == TDStickerTypeKindStickerTypeMask),
		@"thumbId" : thumbId,
		@"thumbUniqueId" : TGStickerRemoteUniqueId(thumbFile),
		@"covers" : [TGFlattenCollectionOf(covers) count] ? covers : stickers,
		@"stickers" : stickers,
	};
}
