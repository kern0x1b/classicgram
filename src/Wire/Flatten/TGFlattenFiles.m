#import "TGFlattenFiles.h"
#import "TGBase64.h"
#import "TDLib.h"
#import "TGFlattenValues.h"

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

TDFile *TGDecodableThumbnailFile(TDThumbnail *thumbnail) {
	TDThumbnailFormatKind kind = thumbnail.format.kind;
	if (kind != TDThumbnailFormatKindThumbnailFormatJpeg && kind != TDThumbnailFormatKindThumbnailFormatPng)
		return nil;
	return thumbnail.file;
}
