#import "TGStickerCoverSource.h"
#import "TGStickerDerivation.h"
#import "TDLib.h"

@interface TGStickerCoverSource ()

@property (nonatomic, assign) TGStickerCoverKind kind;
@property (nonatomic, assign) long long fileId;
@property (nonatomic, copy) NSString *uniqueId;

@end

@implementation TGStickerCoverSource

+ (instancetype)noneSource {
	return [[self alloc] init];
}

+ (instancetype)kind:(TGStickerCoverKind)kind fileId:(long long)fileId uniqueId:(NSString *)uniqueId {
	if (fileId <= 0)
		return [self noneSource];
	if (kind == TGStickerCoverKindThumbnail && uniqueId.length == 0)
		return [self noneSource];
	TGStickerCoverSource *source = [[self alloc] init];
	source.kind = kind;
	source.fileId = fileId;
	source.uniqueId = uniqueId;
	return source;
}

+ (BOOL)stickerIsStill:(TDSticker *)sticker {
	return !(TGStickerIsAnimated(sticker) || TGStickerIsVideo(sticker));
}

+ (instancetype)thumbnailSourceForSticker:(TDSticker *)sticker {
	return [self kind:TGStickerCoverKindThumbnail
			   fileId:TGStickerThumbId(sticker)
			 uniqueId:TGStickerThumbUniqueId(sticker)];
}

+ (instancetype)sourceForSticker:(TDSticker *)sticker {
	if (!sticker)
		return [self noneSource];
	if ([self stickerIsStill:sticker])
		return [self kind:TGStickerCoverKindSticker
				   fileId:TGStickerFileId(sticker)
				 uniqueId:TGStickerUniqueId(sticker)];
	return [self thumbnailSourceForSticker:sticker];
}

+ (instancetype)sourceForSetInfo:(TDStickerSetInfo *)set {
	if (!set)
		return [self noneSource];
	NSArray<TDSticker *> *covers = set.covers;
	for (TDSticker *sticker in covers) {
		if (![self stickerIsStill:sticker])
			continue;
		TGStickerCoverSource *still = [self sourceForSticker:sticker];
		if (still.kind != TGStickerCoverKindNone)
			return still;
	}
	TGStickerCoverSource *own = [self kind:TGStickerCoverKindThumbnail
									fileId:TGStickerThumbnailFileId(set.thumbnail)
								  uniqueId:TGStickerThumbnailUniqueId(set.thumbnail)];
	if (own.kind != TGStickerCoverKindNone)
		return own;
	for (TDSticker *sticker in covers) {
		TGStickerCoverSource *thumbnail = [self thumbnailSourceForSticker:sticker];
		if (thumbnail.kind != TGStickerCoverKindNone)
			return thumbnail;
	}
	return [self noneSource];
}

@end
