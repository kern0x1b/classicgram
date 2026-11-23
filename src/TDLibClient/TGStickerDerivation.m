#import "TGStickerDerivation.h"
#import "TDLib.h"

TDInputFile *TGInputFileWithId(long long fileId) {
	return [[TDInputFileId alloc] initWithIdentifier:(int32_t)fileId];
}

TDStickerType *TGStickerTypeRegular(void) {
	return [[TDStickerTypeRegular alloc] init];
}

TDNewSticker *TGStickerNewStickerObject(NSString *path, NSString *emoji) {
	return [[TDNewSticker alloc] initWithSticker:[[TDInputFileLocal alloc] initWithPath:path]
										  format:[[TDStickerFormatWebp alloc] init]
										  emojis:emoji.length ? emoji : @"🙂"
									maskPosition:nil
										keywords:@[]];
}

int64_t TGStickerFileId(TDSticker *sticker) {
	return sticker.sticker.identifier;
}

int64_t TGStickerThumbId(TDSticker *sticker) {
	return TGStickerThumbnailFileId(sticker.thumbnail);
}

NSString *TGStickerUniqueId(TDSticker *sticker) {
	return sticker.sticker.remote.uniqueId ?: @"";
}

NSString *TGStickerThumbUniqueId(TDSticker *sticker) {
	return TGStickerThumbnailUniqueId(sticker.thumbnail);
}

BOOL TGStickerIsAnimated(TDSticker *sticker) {
	return sticker.format.kind == TDStickerFormatKindStickerFormatTgs;
}

BOOL TGStickerIsVideo(TDSticker *sticker) {
	return sticker.format.kind == TDStickerFormatKindStickerFormatWebm;
}

int64_t TGStickerCustomEmojiId(TDSticker *sticker) {
	TDStickerFullType *fullType = sticker.fullType;
	if (fullType.kind != TDStickerFullTypeKindStickerFullTypeCustomEmoji)
		return 0;
	return ((TDStickerFullTypeCustomEmoji *)fullType).customEmojiId;
}

int64_t TGStickerThumbnailFileId(TDThumbnail *thumbnail) {
	return thumbnail.file.identifier;
}

NSString *TGStickerThumbnailUniqueId(TDThumbnail *thumbnail) {
	return thumbnail.file.remote.uniqueId ?: @"";
}

static BOOL TGStickerPictureIsThumbnail(TDSticker *sticker) {
	return TGStickerIsAnimated(sticker) || TGStickerIsVideo(sticker);
}

int64_t TGStickerPreviewFileId(TDSticker *sticker) {
	return TGStickerPictureIsThumbnail(sticker) ? TGStickerThumbId(sticker) : TGStickerFileId(sticker);
}

NSString *TGStickerPreviewUniqueId(TDSticker *sticker) {
	return TGStickerPictureIsThumbnail(sticker) ? TGStickerThumbUniqueId(sticker) : TGStickerUniqueId(sticker);
}

NSArray<TDSticker *> *TGStickersInCustomEmojiIdOrder(NSArray<TDSticker *> *stickers, NSArray<NSNumber *> *customEmojiIds) {
	NSMutableDictionary<NSNumber *, TDSticker *> *byId = [NSMutableDictionary dictionary];
	for (TDSticker *sticker in stickers) {
		int64_t customEmojiId = TGStickerCustomEmojiId(sticker);
		if (customEmojiId != 0)
			byId[@(customEmojiId)] = sticker;
	}
	NSMutableArray<TDSticker *> *ordered = [NSMutableArray array];
	for (NSNumber *customEmojiId in customEmojiIds) {
		TDSticker *sticker = byId[customEmojiId];
		if (sticker != nil)
			[ordered addObject:sticker];
	}
	return ordered;
}

NSArray<NSArray<TDVectorPathCommand *> *> *TGStickerOutlinePaths(TDOutline *outline) {
	NSMutableArray *paths = [NSMutableArray array];
	for (TDClosedVectorPath *path in outline.paths) {
		NSMutableArray *commands = [NSMutableArray array];
		for (TDVectorPathCommand *command in path.commands) {
			if (!TGStickerOutlineEndPoint(command))
				continue;
			if (command.kind == TDVectorPathCommandKindVectorPathCommandCubicBezierCurve) {
				TDVectorPathCommandCubicBezierCurve *curve = (TDVectorPathCommandCubicBezierCurve *)command;
				if (!curve.startControlPoint || !curve.endControlPoint)
					continue;
			}
			[commands addObject:command];
		}
		if (commands.count)
			[paths addObject:commands];
	}
	return paths;
}

TDPoint *TGStickerOutlineEndPoint(TDVectorPathCommand *command) {
	if (command.kind == TDVectorPathCommandKindVectorPathCommandCubicBezierCurve)
		return ((TDVectorPathCommandCubicBezierCurve *)command).endPoint;
	if (command.kind == TDVectorPathCommandKindVectorPathCommandLine)
		return ((TDVectorPathCommandLine *)command).endPoint;
	return nil;
}

NSArray<NSString *> *TGStickerEmojiCategoryEmojis(TDEmojiCategory *category) {
	if (category.source.kind == TDEmojiCategorySourceKindEmojiCategorySourceSearch)
		return ((TDEmojiCategorySourceSearch *)category.source).emojis;
	return @[];
}

NSArray *TGStickerEmojiSuggestionEntries(TDEmojiKeywords *keywords) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDEmojiKeyword *entry in keywords.emojiKeywords) {
		if (!entry.emoji.length)
			continue;
		[out addObject:entry];
	}
	return out;
}
