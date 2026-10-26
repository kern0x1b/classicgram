#import "TGFlattenGifs.h"
#import "TGFlattenValues.h"
#import "TDThumbnailFormat.h"

static NSDictionary *TGFGDict(id value) {
	return [value isKindOfClass:[NSDictionary class]] ? value : nil;
}

static NSString *TGFGString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

static NSNumber *TGFGNumber(id value) {
	if ([value isKindOfClass:[NSNumber class]])
		return value;
	if ([value isKindOfClass:[NSString class]])
		return [NSNumber numberWithLongLong:TGFlattenLongLong(value)];
	return @0;
}

static NSString *TGFGUniqueId(NSDictionary *file) {
	return TGFGString(TGFlattenDictOf(TGFGDict(TGFlattenDictOf(file)[@"remote"]))[@"unique_id"]) ?: @"";
}

NSDictionary *TGFlattenAnimation(id object) {
	NSDictionary *animation = TGFGDict(object);
	NSDictionary *file = TGFGDict(TGFlattenDictOf(animation)[@"animation"]);
	NSNumber *fileId = TGFlattenDictOf(file)[@"id"];
	if (![fileId isKindOfClass:[NSNumber class]])
		return nil;

	NSDictionary *thumbnail = TGFGDict(TGFlattenDictOf(animation)[@"thumbnail"]);
	NSDictionary *thumbFile = TGFGDict(TGFlattenDictOf(thumbnail)[@"file"]);
	NSNumber *thumbId = TGFlattenDictOf(thumbFile)[@"id"];
	if (![thumbId isKindOfClass:[NSNumber class]])
		thumbId = @0;

	NSString *thumbFormat = TGFGString(TGFlattenDictOf(TGFGDict(TGFlattenDictOf(thumbnail)[@"format"]))[@"@type"]) ?: @"";
	BOOL thumbIsVideo = TDThumbnailFormatKindForTypeName(thumbFormat) == TDThumbnailFormatKindThumbnailFormatMpeg4 ||
		TDThumbnailFormatKindForTypeName(thumbFormat) == TDThumbnailFormatKindThumbnailFormatWebm;
	if (TDThumbnailFormatKindForTypeName(thumbFormat) == TDThumbnailFormatKindThumbnailFormatWebm ||
		TDThumbnailFormatKindForTypeName(thumbFormat) == TDThumbnailFormatKindThumbnailFormatTgs)
		thumbId = @0;

	NSMutableDictionary *out = [NSMutableDictionary dictionaryWithDictionary:@{
		@"fileId" : fileId,
		@"thumbId" : thumbId,
		@"thumbIsVideo" : @(thumbIsVideo),
		@"thumbUniqueId" : TGFGUniqueId(thumbFile),
		@"uniqueId" : TGFGUniqueId(file),
		@"width" : TGFGNumber(TGFlattenDictOf(animation)[@"width"]),
		@"height" : TGFGNumber(TGFlattenDictOf(animation)[@"height"]),
		@"duration" : TGFGNumber(TGFlattenDictOf(animation)[@"duration"]),
		@"mimeType" : TGFGString(TGFlattenDictOf(animation)[@"mime_type"]) ?: @"",
		@"title" : TGFGString(TGFlattenDictOf(animation)[@"file_name"]) ?: @"",
	}];

	NSDictionary *mini = TGFGDict(TGFlattenDictOf(animation)[@"minithumbnail"]);
	if (mini != nil)
		out[@"minithumbnail"] = mini;
	return out;
}
