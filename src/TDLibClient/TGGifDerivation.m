#import "TGGifDerivation.h"
#import "TDAnimation.h"
#import "TDFile.h"
#import "TDRemoteFile.h"
#import "TDThumbnail.h"
#import "TDThumbnailFormat.h"

TDFile *TGGifPreviewFile(TDAnimation *animation) {
	TDThumbnailFormatKind kind = animation.thumbnail.format.kind;
	if (kind == TDThumbnailFormatKindThumbnailFormatWebm || kind == TDThumbnailFormatKindThumbnailFormatTgs)
		return nil;
	return animation.thumbnail.file;
}

BOOL TGGifPreviewIsVideo(TDAnimation *animation) {
	TDThumbnailFormatKind kind = animation.thumbnail.format.kind;
	return kind == TDThumbnailFormatKindThumbnailFormatMpeg4 || kind == TDThumbnailFormatKindThumbnailFormatWebm;
}

NSString *TGGifPreviewUniqueId(TDAnimation *animation) {
	return animation.thumbnail.file.remote.uniqueId ?: @"";
}
