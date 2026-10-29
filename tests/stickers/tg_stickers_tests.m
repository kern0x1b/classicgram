#import "tg_stickers_tests.h"
#import "TDLib.h"
#import "TDStickerSets.h"
#import "TDStickerSetInfo.h"
#import "TDCheckStickerSetNameResult.h"
#import "TDSticker.h"
#import "TDFile.h"
#import "TDOutline.h"
#import "TDEmojiCategory.h"
#import "TDEmojiKeywords.h"
#import "../../src/TDLibClient/TGStickerDerivation.h"

TGTestOutcome TGStickersTestDecodesInstalledSetListAndTotal(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStickerSets *sets = [TDStickerSets objectWithJSON:@{
		@"@type" : @"stickerSets",
		@"total_count" : @2,
		@"sets" : @[
			@{@"@type" : @"stickerSetInfo", @"id" : @11, @"title" : @"Cats", @"name" : @"cats",
				@"is_installed" : @YES, @"is_archived" : @NO, @"is_viewed" : @YES},
			@{@"@type" : @"stickerSetInfo", @"id" : @12, @"title" : @"Dogs", @"name" : @"dogs",
				@"is_installed" : @NO, @"is_archived" : @YES, @"is_viewed" : @NO},
		],
	}];

	TGTestExpectEqualInteger(&outcome, sets.totalCount, 2,
			"the total count is the one TDLib sent");
	TGTestExpectEqualInteger(&outcome, sets.sets.count, 2,
			"both sets decode");
	TGTestExpectTrue(&outcome, [sets.sets[0].name isEqualToString:@"cats"],
			"a set keeps its short name");
	TGTestExpectEqualLongLong(&outcome, sets.sets[1].identifier, 12,
			"a set keeps its identifier");
	TGTestExpectTrue(&outcome, sets.sets[0].isInstalled && !sets.sets[1].isInstalled,
			"installed state is read per set");
	TGTestExpectTrue(&outcome, sets.sets[1].isArchived && !sets.sets[1].isViewed,
			"archived and viewed state are read per set");

	return outcome;
}

TGTestOutcome TGStickersTestCheckNameResultKinds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDCheckStickerSetNameResult *available = [TDCheckStickerSetNameResult objectWithJSON:@{
		@"@type" : @"checkStickerSetNameResultOk"}];
	TDCheckStickerSetNameResult *taken = [TDCheckStickerSetNameResult objectWithJSON:@{
		@"@type" : @"checkStickerSetNameResultNameOccupied"}];
	TDCheckStickerSetNameResult *malformed = [TDCheckStickerSetNameResult objectWithJSON:@{
		@"@type" : @"checkStickerSetNameResultNameInvalid"}];

	TGTestExpectTrue(&outcome, available.kind ==TDCheckStickerSetNameResultKindCheckStickerSetNameResultOk,
			"a free name is the ok result");
	TGTestExpectTrue(&outcome, taken.kind == TDCheckStickerSetNameResultKindCheckStickerSetNameResultNameOccupied,
			"a taken name is the occupied result");
	TGTestExpectTrue(&outcome, malformed.kind == TDCheckStickerSetNameResultKindCheckStickerSetNameResultNameInvalid,
			"a malformed name is the invalid result");

	return outcome;
}

TGTestOutcome TGStickersTestStickerDecodesFileIdentifierForFavourites(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSticker *sticker = [TDSticker objectWithJSON:@{
		@"@type" : @"sticker",
		@"set_id" : @11,
		@"width" : @512,
		@"height" : @512,
		@"emoji" : @"🙂",
		@"sticker" : @{@"@type" : @"file", @"id" : @42},
	}];

	TGTestExpectEqualLongLong(&outcome, sticker.sticker.identifier, 42,
			"the favourite lookup compares the file identifier of the sticker");
	TGTestExpectEqualLongLong(&outcome, sticker.setId, 11,
			"a sticker keeps the identifier of its set");
	TGTestExpectTrue(&outcome, [sticker.emoji isEqualToString:@"🙂"],
			"a sticker keeps its emoji");

	return outcome;
}

TGTestOutcome TGStickersTestOutlineDerivesLinesAndCurves(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDOutline *outline = [TDOutline objectWithJSON:@{
		@"@type" : @"outline",
		@"paths" : @[
			@{@"@type" : @"closedVectorPath", @"commands" : @[
				@{@"@type" : @"vectorPathCommandLine",
					@"end_point" : @{@"@type" : @"point", @"x" : @1.5, @"y" : @2.0}},
				@{@"@type" : @"vectorPathCommandCubicBezierCurve",
					@"start_control_point" : @{@"@type" : @"point", @"x" : @3.0, @"y" : @4.0},
					@"end_control_point" : @{@"@type" : @"point", @"x" : @5.0, @"y" : @6.0},
					@"end_point" : @{@"@type" : @"point", @"x" : @7.0, @"y" : @8.0}},
			]},
		],
	}];

	NSArray *paths = TGStickerOutlinePaths(outline);
	TGTestExpectEqualInteger(&outcome, paths.count, 1,
			"a closed path with commands is kept as one path");
	NSArray *commands = paths.firstObject;
	TGTestExpectEqualInteger(&outcome, commands.count, 2,
			"both commands of the path are kept");
	if (commands.count == 2) {
		TDVectorPathCommandLine *line = commands[0];
		TDVectorPathCommandCubicBezierCurve *curve = commands[1];
		TGTestExpectTrue(&outcome, line.kind == TDVectorPathCommandKindVectorPathCommandLine,
			"a command without control points is a line");
		TGTestExpectEqualDouble(&outcome, TGStickerOutlineEndPoint(line).x, 1.5, 0.0001,
			"a line ends at its end point");
		TGTestExpectEqualDouble(&outcome, TGStickerOutlineEndPoint(line).y, 2.0, 0.0001,
			"a line ends at its end point on the y axis");
		TGTestExpectTrue(&outcome, curve.kind == TDVectorPathCommandKindVectorPathCommandCubicBezierCurve,
			"a cubic command is a curve");
		TGTestExpectEqualDouble(&outcome, curve.startControlPoint.x, 3.0, 0.0001,
			"a curve keeps its start control point");
		TGTestExpectEqualDouble(&outcome, curve.endControlPoint.y, 6.0, 0.0001,
			"a curve keeps its end control point");
		TGTestExpectEqualDouble(&outcome, TGStickerOutlineEndPoint(curve).x, 7.0, 0.0001,
			"a curve ends at its end point");
	}

	return outcome;
}

TGTestOutcome TGStickersTestOutlineDropsCommandsWithoutEndOrControlPoints(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDOutline *outline = [TDOutline objectWithJSON:@{
		@"@type" : @"outline",
		@"paths" : @[
			@{@"@type" : @"closedVectorPath", @"commands" : @[
				@{@"@type" : @"vectorPathCommandLine"},
			]},
			@{@"@type" : @"closedVectorPath", @"commands" : @[
				@{@"@type" : @"vectorPathCommandCubicBezierCurve",
					@"end_point" : @{@"@type" : @"point", @"x" : @1.0, @"y" : @1.0}},
			]},
		],
	}];

	TGTestExpectEqualInteger(&outcome, TGStickerOutlinePaths(outline).count, 0,
			"a path whose commands have no end point, or a curve without its control points, is dropped");

	return outcome;
}

TGTestOutcome TGStickersTestEmojiCategoryNamesSearchEmojisOnly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDEmojiCategory *search = [TDEmojiCategory objectWithJSON:@{
		@"@type" : @"emojiCategory",
		@"name" : @"Smiles",
		@"source" : @{@"@type" : @"emojiCategorySourceSearch", @"emojis" : @[@"😀", @"😃"]},
		@"is_greeting" : @YES,
	}];
	TGTestExpectTrue(&outcome, [search.name isEqualToString:@"Smiles"],
		"a category keeps its name");
	TGTestExpectTrue(&outcome, search.isGreeting,
		"a greeting category is marked as one");
	TGTestExpectEqualInteger(&outcome, TGStickerEmojiCategoryEmojis(search).count, 2,
		"a search category lists its emojis");
	TGTestExpectTrue(&outcome, search.icon == nil,
		"a category without an icon has no icon");

	TDEmojiCategory *premium = [TDEmojiCategory objectWithJSON:@{
		@"@type" : @"emojiCategory",
		@"name" : @"Premium",
		@"source" : @{@"@type" : @"emojiCategorySourcePremium"},
		@"is_greeting" : @NO,
	}];
	TGTestExpectEqualInteger(&outcome, TGStickerEmojiCategoryEmojis(premium).count, 0,
		"a premium category lists no emojis of its own");

	return outcome;
}

TGTestOutcome TGStickersTestEmojiSuggestionsSkipEntriesWithoutAnEmoji(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDEmojiKeywords *keywords = [TDEmojiKeywords objectWithJSON:@{
		@"@type" : @"emojiKeywords",
		@"emoji_keywords" : @[
			@{@"@type" : @"emojiKeyword", @"emoji" : @"🙂", @"keyword" : @"smile"},
			@{@"@type" : @"emojiKeyword", @"emoji" : @"", @"keyword" : @"empty"},
		],
	}];
	NSArray *entries = TGStickerEmojiSuggestionEntries(keywords);

	TGTestExpectEqualInteger(&outcome, entries.count, 1,
			"an entry without an emoji is not a suggestion");
	TGTestExpectTrue(&outcome, [entries.firstObject[@"keyword"] isEqualToString:@"smile"],
			"a suggestion keeps the keyword of its emoji");

	return outcome;
}

TGTestOutcome TGStickersTestFormatHelpersReadTheStickerFormat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSticker *tgs = [TDSticker objectWithJSON:@{
		@"@type" : @"sticker",
		@"id" : @502,
		@"set_id" : @10,
		@"emoji" : @"\U0001F600",
		@"format" : @{@"@type" : @"stickerFormatTgs"},
		@"sticker" : @{@"@type" : @"file", @"id" : @502},
	}];
	TGTestExpectTrue(&outcome, TGStickerIsAnimated(tgs),
		"a stickerFormatTgs sticker must be animated");
	TGTestExpectTrue(&outcome, !TGStickerIsVideo(tgs),
		"a stickerFormatTgs sticker must not be a video");

	TDSticker *webm = [TDSticker objectWithJSON:@{
		@"@type" : @"sticker",
		@"id" : @503,
		@"format" : @{@"@type" : @"stickerFormatWebm"},
		@"sticker" : @{@"@type" : @"file", @"id" : @503},
	}];
	TGTestExpectTrue(&outcome, !TGStickerIsAnimated(webm),
		"a stickerFormatWebm sticker must not be animated");
	TGTestExpectTrue(&outcome, TGStickerIsVideo(webm),
		"a stickerFormatWebm sticker must be a video");

	return outcome;
}

TGTestOutcome TGStickersTestIdentifiersAndCustomEmojiIdReadTheTypedSticker(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSticker *webp = [TDSticker objectWithJSON:@{
		@"@type" : @"sticker",
		@"id" : @501,
		@"set_id" : @10,
		@"width" : @512,
		@"height" : @512,
		@"emoji" : @"\U0001F600",
		@"format" : @{@"@type" : @"stickerFormatWebp"},
		@"full_type" : @{@"@type" : @"stickerFullTypeRegular"},
		@"sticker" : @{@"@type" : @"file", @"id" : @501, @"remote" : @{@"@type" : @"remoteFile", @"unique_id" : @"AAAA501"}},
		@"thumbnail" : @{@"@type" : @"thumbnail", @"width" : @100, @"height" : @100, @"file" : @{@"@type" : @"file", @"id" : @601, @"remote" : @{@"@type" : @"remoteFile", @"unique_id" : @"AAAA601"}}},
	}];

	TGTestExpectEqualLongLong(&outcome, TGStickerFileId(webp), 501,
		"a sticker's file id is its sticker file identifier");
	TGTestExpectTrue(&outcome, [TGStickerUniqueId(webp) isEqualToString:@"AAAA501"],
		"a sticker's unique id comes from its remote file");
	TGTestExpectEqualLongLong(&outcome, TGStickerThumbId(webp), 601,
		"a sticker's thumbnail id comes from the thumbnail file");
	TGTestExpectTrue(&outcome, [TGStickerThumbUniqueId(webp) isEqualToString:@"AAAA601"],
		"a sticker's thumbnail unique id comes from the thumbnail's remote file");
	TGTestExpectEqualLongLong(&outcome, webp.setId, 10,
		"a sticker keeps the set it belongs to");
	TGTestExpectEqualLongLong(&outcome, TGStickerCustomEmojiId(webp), 0,
		"a regular sticker has no custom emoji id");

	TDSticker *custom = [TDSticker objectWithJSON:@{
		@"@type" : @"sticker",
		@"id" : @504,
		@"full_type" : @{@"@type" : @"stickerFullTypeCustomEmoji", @"custom_emoji_id" : @12345},
		@"sticker" : @{@"@type" : @"file", @"id" : @504},
	}];
	TGTestExpectEqualLongLong(&outcome, TGStickerCustomEmojiId(custom), 12345,
		"a custom emoji sticker exposes its custom emoji id");

	return outcome;
}
