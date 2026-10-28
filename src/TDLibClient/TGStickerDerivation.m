#import "TGStickerDerivation.h"
#import "TDOutline.h"
#import "TDClosedVectorPath.h"
#import "TDVectorPathCommand.h"
#import "TDVectorPathCommandLine.h"
#import "TDVectorPathCommandCubicBezierCurve.h"
#import "TDPoint.h"
#import "TDSticker.h"
#import "TDEmojiCategory.h"
#import "TDEmojiCategorySource.h"
#import "TDEmojiCategorySourceSearch.h"
#import "TDEmojiKeywords.h"
#import "TDEmojiKeyword.h"
#import "TGFlattenStickers.h"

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
	NSDictionary *icon = TGFlattenSticker(category.icon.rawJSON);
	if (icon)
		[entry setObject:icon forKey:@"icon"];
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
