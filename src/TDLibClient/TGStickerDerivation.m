#import "TGStickerDerivation.h"
#import "TDLib.h"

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

NSArray *TGStickerOutlinePaths(TDOutline *outline) {
	NSMutableArray *paths = [NSMutableArray array];
	for (TDClosedVectorPath *path in outline.paths) {
		NSMutableArray *commands = [NSMutableArray array];
		for (TDVectorPathCommand *command in path.commands) {
			if (command.kind == TDVectorPathCommandKindVectorPathCommandCubicBezierCurve) {
				TDVectorPathCommandCubicBezierCurve *curve = (TDVectorPathCommandCubicBezierCurve *) command;
				TDPoint *end = curve.endPoint;
				TDPoint *c1 = curve.startControlPoint;
				TDPoint *c2 = curve.endControlPoint;
				if (!end || !c1 || !c2)
					continue;
				[commands addObject:@{
					@"type" : @"curve",
					@"x" : @(end.x),
					@"y" : @(end.y),
					@"c1x" : @(c1.x),
					@"c1y" : @(c1.y),
					@"c2x" : @(c2.x),
					@"c2y" : @(c2.y),
				}];
			} else if (command.kind == TDVectorPathCommandKindVectorPathCommandLine) {
				TDPoint *end = ((TDVectorPathCommandLine *) command).endPoint;
				if (!end)
					continue;
				[commands addObject:@{
					@"type" : @"line",
					@"x" : @(end.x),
					@"y" : @(end.y),
				}];
			}
		}
		if (commands.count)
			[paths addObject:commands];
	}
	return paths;
}

NSDictionary *TGStickerEmojiCategoryEntry(TDEmojiCategory *category) {
	NSMutableArray *emojis = [NSMutableArray array];
	if (category.source.kind == TDEmojiCategorySourceKindEmojiCategorySourceSearch)
		[emojis addObjectsFromArray:((TDEmojiCategorySourceSearch *) category.source).emojis];
	NSMutableDictionary *entry = [NSMutableDictionary dictionary];
	[entry setObject:category.name forKey:@"name"];
	[entry setObject:@(category.isGreeting) forKey:@"isGreeting"];
	[entry setObject:emojis forKey:@"emojis"];
	if (category.icon)
		[entry setObject:category.icon forKey:@"icon"];
	return entry;
}

NSArray *TGStickerEmojiSuggestionEntries(TDEmojiKeywords *keywords) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDEmojiKeyword *entry in keywords.emojiKeywords) {
		if (!entry.emoji.length)
			continue;
		[out addObject:@{@"emoji" : entry.emoji, @"keyword" : entry.keyword}];
	}
	return out;
}
