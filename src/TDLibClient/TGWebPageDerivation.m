#import "TGWebPageDerivation.h"
#import "TGStringTruncation.h"
#import "TDLib.h"

NSString *TGWebPageKindName(NSString *typeName, NSString *prefix) {
	NSString *name = typeName;
	if (prefix.length && name.length > prefix.length && [name hasPrefix:prefix])
		name = [name substringFromIndex:prefix.length];
	if (name.length == 0)
		return nil;
	return TGStringWithFirstCharacterLowercased(name);
}

void TGWebPageSetString(NSMutableDictionary *out, NSString *key, NSString *value) {
	if (value.length)
		out[key] = value;
}

NSNumber *TGWebPageFileId(TDFile *file) {
	if (!file)
		return nil;
	return @(file.identifier);
}

static TDPhotoSize *TGWebPageBiggestSize(TDPhoto *photo) {
	TDPhotoSize *best = nil;
	int64_t bestArea = -1;
	for (TDPhotoSize *size in photo.sizes) {
		int64_t area = (int64_t)size.width * (int64_t)size.height;
		if (area > bestArea) {
			bestArea = area;
			best = size;
		}
	}
	return best;
}

void TGWebPageAddPhoto(NSMutableDictionary *out, TDPhoto *photo) {
	TDPhotoSize *size = TGWebPageBiggestSize(photo);
	NSNumber *fileId = TGWebPageFileId(size.photo);
	if (!fileId)
		return;
	out[@"photoFileId"] = fileId;
	out[@"width"] = @(size.width);
	out[@"height"] = @(size.height);
}

void TGWebPageAddThumbnail(NSMutableDictionary *out, TDThumbnail *thumbnail) {
	NSNumber *fileId = TGWebPageFileId(thumbnail.file);
	if (!fileId)
		return;
	out[@"photoFileId"] = fileId;
	if (!out[@"width"]) {
		out[@"width"] = @(thumbnail.width);
		out[@"height"] = @(thumbnail.height);
	}
}
