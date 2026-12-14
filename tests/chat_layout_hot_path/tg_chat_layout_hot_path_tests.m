#import "tg_chat_layout_hot_path_tests.h"
#import "../../src/Screens/Chat/TGBubbleReuseIdentifier.h"
#import "../../src/Utilities/TGByteFormat.h"
#import "../../src/Wire/Message/TGPageBlocks.h"
#import "TGStrings.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import <Foundation/Foundation.h>

static NSString *TGReferenceFormatBytes(long long bytes) {
	if (bytes < 1024)
		return TGStr_FileSize_B([NSString stringWithFormat:@"%lld", bytes]);

	double kb = bytes / 1024.0;
	double roundedKb = round(kb);
	if (roundedKb < 1024.0)
		return TGStr_FileSize_KB([NSString stringWithFormat:@"%.0f", roundedKb]);

	double mb = bytes / (1024.0 * 1024.0);
	double roundedMb = round(mb * 10.0) / 10.0;
	if (roundedMb < 1024.0)
		return TGStr_FileSize_MB([NSString stringWithFormat:@"%.1f", roundedMb]);

	double gb = bytes / (1024.0 * 1024.0 * 1024.0);
	return TGStr_FileSize_GB([NSString stringWithFormat:@"%.2f", gb]);
}

static NSString *TGReferenceReuseIdentifier(TDMessageContentKind kind,
	BOOL isAlbum,
	BOOL isService,
	BOOL isAnimatedSticker,
	BOOL rendersAsSticker,
	BOOL burnsOnOpening) {
	if (isAlbum)
		return @"TGBubbleCell.Album";
	if (isService)
		return @"TGBubbleCell.Service";
	if (kind == TDMessageContentKindMessageRichMessage)
		return @"TGBubbleCell.RichMessage";
	if (kind == TDMessageContentKindMessagePoll)
		return @"TGBubbleCell.Poll";
	if (kind == TDMessageContentKindMessageChecklist)
		return @"TGBubbleCell.Checklist";
	if (kind == TDMessageContentKindMessageCall || kind == TDMessageContentKindMessageGroupCall)
		return @"TGBubbleCell.Call";
	if (kind == TDMessageContentKindMessageDocument || kind == TDMessageContentKindMessageAudio ||
		kind == TDMessageContentKindMessageContact)
		return @"TGBubbleCell.File";
	if (kind == TDMessageContentKindMessageVideoNote)
		return burnsOnOpening ? @"TGBubbleCell.Text" : @"TGBubbleCell.VideoNote";
	if (isAnimatedSticker)
		return @"TGBubbleCell.AnimatedSticker";
	if (kind == TDMessageContentKindMessageSticker)
		return @"TGBubbleCell.Sticker";
	if (kind == TDMessageContentKindMessageAnimatedEmoji || kind == TDMessageContentKindMessageDice)
		return rendersAsSticker ? @"TGBubbleCell.Sticker" : @"TGBubbleCell.BareEmoji";
	if (kind == TDMessageContentKindMessageVoiceNote)
		return @"TGBubbleCell.Voice";
	if (kind == TDMessageContentKindMessageText)
		return @"TGBubbleCell.Text";
	if (kind == TDMessageContentKindMessagePhoto || kind == TDMessageContentKindMessageVideo ||
		kind == TDMessageContentKindMessageAnimation)
		return burnsOnOpening ? @"TGBubbleCell.Text" : @"TGBubbleCell.Photo";
	if (kind == TDMessageContentKindMessageLocation || kind == TDMessageContentKindMessageVenue ||
		kind == TDMessageContentKindMessageLiveLocation)
		return @"TGBubbleCell.Location";
	return @"TGBubbleCell.Text";
}

static void TGReferenceMediaSize(TDPageBlock *block, NSInteger *width, NSInteger *height) {
	TDPageBlock *media = TGPageBlockMedia(block);
	switch (media.kind) {
		case TDPageBlockKindPageBlockPhoto: {
			TDPhotoSize *size = TGPageBiggestPhotoSize(((TDPageBlockPhoto *)media).photo);
			*width = size.width;
			*height = size.height;
			return;
		}
		case TDPageBlockKindPageBlockAnimation:
			*width = ((TDPageBlockAnimation *)media).animation.width;
			*height = ((TDPageBlockAnimation *)media).animation.height;
			return;
		case TDPageBlockKindPageBlockVideo:
			*width = ((TDPageBlockVideo *)media).video.width;
			*height = ((TDPageBlockVideo *)media).video.height;
			return;
		case TDPageBlockKindPageBlockTitle:
		case TDPageBlockKindPageBlockSubtitle:
		case TDPageBlockKindPageBlockAuthorDate:
		case TDPageBlockKindPageBlockHeader:
		case TDPageBlockKindPageBlockSubheader:
		case TDPageBlockKindPageBlockSectionHeading:
		case TDPageBlockKindPageBlockKicker:
		case TDPageBlockKindPageBlockParagraph:
		case TDPageBlockKindPageBlockPreformatted:
		case TDPageBlockKindPageBlockFooter:
		case TDPageBlockKindPageBlockThinking:
		case TDPageBlockKindPageBlockDivider:
		case TDPageBlockKindPageBlockMathematicalExpression:
		case TDPageBlockKindPageBlockAnchor:
		case TDPageBlockKindPageBlockList:
		case TDPageBlockKindPageBlockBlockQuote:
		case TDPageBlockKindPageBlockExpandableBlockQuote:
		case TDPageBlockKindPageBlockPullQuote:
		case TDPageBlockKindPageBlockAudio:
		case TDPageBlockKindPageBlockDocument:
		case TDPageBlockKindPageBlockVoiceNote:
		case TDPageBlockKindPageBlockCover:
		case TDPageBlockKindPageBlockEmbedded:
		case TDPageBlockKindPageBlockEmbeddedPost:
		case TDPageBlockKindPageBlockCollage:
		case TDPageBlockKindPageBlockSlideshow:
		case TDPageBlockKindPageBlockChatLink:
		case TDPageBlockKindPageBlockTable:
		case TDPageBlockKindPageBlockDetails:
		case TDPageBlockKindPageBlockRelatedArticles:
		case TDPageBlockKindPageBlockMap:
		case TDPageBlockKindPageBlockButtonRow:
		case TDPageBlockKindPageBlockUnsupported:
		case TDPageBlockKindUnknown:
			*width = 0;
			*height = 0;
			return;
	}
}

static NSArray<NSNumber *> *TGHotPathByteSizes(void) {
	return @[ @(-5), @0, @1, @511, @512, @1023, @1024, @1600, @51200,
		@1048576, @2621440, @1048500, @1073741824, @5637144576LL ];
}

static NSArray *TGHotPathKinds(void) {
	return @[ @(TDMessageContentKindUnknown), @(TDMessageContentKindMessageRichMessage), @(TDMessageContentKindMessagePoll),
		@(TDMessageContentKindMessageChecklist), @(TDMessageContentKindMessageCall), @(TDMessageContentKindMessageGroupCall),
		@(TDMessageContentKindMessageDocument), @(TDMessageContentKindMessageAudio), @(TDMessageContentKindMessageContact),
		@(TDMessageContentKindMessageVideoNote), @(TDMessageContentKindMessageSticker), @(TDMessageContentKindMessageAnimatedEmoji),
		@(TDMessageContentKindMessageDice), @(TDMessageContentKindMessageVoiceNote), @(TDMessageContentKindMessageText),
		@(TDMessageContentKindMessagePhoto), @(TDMessageContentKindMessageVideo), @(TDMessageContentKindMessageAnimation),
		@(TDMessageContentKindMessageLocation), @(TDMessageContentKindMessageVenue), @(TDMessageContentKindMessageLiveLocation) ];
}

static NSArray<TDPageBlock *> *TGHotPathBlocks(void) {
	TDPageBlock *photo = [TDPageBlock objectWithJSON:TDFixtureJSON(@"pageBlockPhoto", @{
		@"photo" : TDFixtureJSON(@"photo", @{
			@"sizes" : @[
				TDFixtureJSON(@"photoSize", @{ @"width" : @320, @"height" : @240 }),
				TDFixtureJSON(@"photoSize", @{ @"width" : @1280, @"height" : @960 }),
			],
		}),
	})];
	TDPageBlock *animation = [TDPageBlock objectWithJSON:TDFixtureJSON(@"pageBlockAnimation", @{
		@"animation" : TDFixtureJSON(@"animation", @{ @"width" : @640, @"height" : @480 }),
	})];
	TDPageBlock *video = [TDPageBlock objectWithJSON:TDFixtureJSON(@"pageBlockVideo", @{
		@"video" : TDFixtureJSON(@"video", @{ @"width" : @1920, @"height" : @1080 }),
	})];
	TDPageBlock *title = [TDPageBlock objectWithJSON:TDFixtureJSON(@"pageBlockTitle", @{
		@"title" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"Headline" }),
	})];
	return @[ photo, animation, video, title ];
}

static volatile NSUInteger TGHotPathSink = 0;

static NSString *TGHotPathCellIdentifier(TDMessageContentKind kind, BOOL isAlbum, BOOL isService, BOOL isAnimatedSticker,
		BOOL rendersAsSticker, BOOL burnsOnOpening) {
	return TGBubbleReuseIdentifierForCellKind(TGBubbleCellKindForMessage(kind, isAlbum, isService,
			isAnimatedSticker, rendersAsSticker, burnsOnOpening));
}

TGTestOutcome TGChatLayoutHotPathTestCachedResultsMatchUncached(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	for (NSNumber *value in TGHotPathByteSizes()) {
		long long bytes = value.longLongValue;
		TGTestExpectTrue(&outcome,
			[TGMediaFormatBytes(bytes) isEqualToString:TGReferenceFormatBytes(bytes)],
			"a memoised byte count must equal the formatted value of the first call");
	}

	for (NSNumber *entry in TGHotPathKinds()) {
		TDMessageContentKind kind = (TDMessageContentKind)entry.integerValue;
		for (NSUInteger flags = 0; flags < 32; flags++) {
			BOOL isAlbum = (flags & 1) != 0;
			BOOL isService = (flags & 2) != 0;
			BOOL isAnimatedSticker = (flags & 4) != 0;
			BOOL rendersAsSticker = (flags & 8) != 0;
			BOOL burnsOnOpening = (flags & 16) != 0;
			TGTestExpectTrue(&outcome,
				[TGHotPathCellIdentifier(kind, isAlbum, isService, isAnimatedSticker, rendersAsSticker, burnsOnOpening)
					isEqualToString:TGReferenceReuseIdentifier(kind, isAlbum, isService, isAnimatedSticker, rendersAsSticker, burnsOnOpening)],
				"every kind and flag combination must keep its original cell identifier");
		}
	}

	for (TDPageBlock *block in TGHotPathBlocks()) {
		NSInteger expectedWidth = 0;
		NSInteger expectedHeight = 0;
		NSInteger actualWidth = 0;
		NSInteger actualHeight = 0;
		TGReferenceMediaSize(block, &expectedWidth, &expectedHeight);
		TGPageMediaSize(block, &actualWidth, &actualHeight);
		TGTestExpectEqualInteger(&outcome, actualWidth, expectedWidth,
			"a memoised media width must equal the width computed from the block");
		TGTestExpectEqualInteger(&outcome, actualHeight, expectedHeight,
			"a memoised media height must equal the height computed from the block");
	}

	NSInteger nilWidth = -1;
	NSInteger nilHeight = -1;
	TGPageMediaSize(nil, &nilWidth, &nilHeight);
	TGTestExpectEqualInteger(&outcome, nilWidth, 0,
		"a missing block must still produce a zero width");
	TGTestExpectEqualInteger(&outcome, nilHeight, 0,
		"a missing block must still produce a zero height");

	return outcome;
}

static void TGHotPathMeasure(CFAbsoluteTime *times) {
	NSArray<NSNumber *> *sizes = TGHotPathByteSizes();
	NSArray *kinds = TGHotPathKinds();
	NSArray<TDPageBlock *> *blocks = TGHotPathBlocks();

	CFAbsoluteTime start = CFAbsoluteTimeGetCurrent();
	for (NSUInteger round = 0; round < 8000; round++) {
		for (NSNumber *value in sizes)
			TGHotPathSink += TGReferenceFormatBytes(value.longLongValue).length;
	}
	CFAbsoluteTime uncachedBytes = CFAbsoluteTimeGetCurrent() - start;

	start = CFAbsoluteTimeGetCurrent();
	for (NSUInteger round = 0; round < 8000; round++) {
		for (NSNumber *value in sizes)
			TGHotPathSink += TGMediaFormatBytes(value.longLongValue).length;
	}
	CFAbsoluteTime cachedBytes = CFAbsoluteTimeGetCurrent() - start;

	start = CFAbsoluteTimeGetCurrent();
	for (NSUInteger round = 0; round < 2000; round++) {
		for (NSNumber *entry in kinds) {
			TDMessageContentKind kind = (TDMessageContentKind)entry.integerValue;
			TGHotPathSink += [TGReferenceReuseIdentifier(kind, NO, NO, NO, NO, NO) length];
			TGHotPathSink += [TGReferenceReuseIdentifier(kind, NO, NO, NO, YES, YES) length];
			TGHotPathSink += [TGReferenceReuseIdentifier(kind, YES, NO, NO, NO, NO) length];
			TGHotPathSink += [TGReferenceReuseIdentifier(kind, NO, YES, YES, NO, NO) length];
		}
	}
	CFAbsoluteTime uncachedReuse = CFAbsoluteTimeGetCurrent() - start;

	start = CFAbsoluteTimeGetCurrent();
	for (NSUInteger round = 0; round < 2000; round++) {
		for (NSNumber *entry in kinds) {
			TDMessageContentKind kind = (TDMessageContentKind)entry.integerValue;
			TGHotPathSink += [TGHotPathCellIdentifier(kind, NO, NO, NO, NO, NO) length];
			TGHotPathSink += [TGHotPathCellIdentifier(kind, NO, NO, NO, YES, YES) length];
			TGHotPathSink += [TGHotPathCellIdentifier(kind, YES, NO, NO, NO, NO) length];
			TGHotPathSink += [TGHotPathCellIdentifier(kind, NO, YES, YES, NO, NO) length];
		}
	}
	CFAbsoluteTime cachedReuse = CFAbsoluteTimeGetCurrent() - start;

	start = CFAbsoluteTimeGetCurrent();
	for (NSUInteger round = 0; round < 4000; round++) {
		for (TDPageBlock *block in blocks) {
			NSInteger width = 0;
			NSInteger height = 0;
			TGReferenceMediaSize(block, &width, &height);
			TGHotPathSink += (NSUInteger)(width + height);
		}
	}
	CFAbsoluteTime uncachedMedia = CFAbsoluteTimeGetCurrent() - start;

	start = CFAbsoluteTimeGetCurrent();
	for (NSUInteger round = 0; round < 4000; round++) {
		for (TDPageBlock *block in blocks) {
			NSInteger width = 0;
			NSInteger height = 0;
			TGPageMediaSize(block, &width, &height);
			TGHotPathSink += (NSUInteger)(width + height);
		}
	}
	CFAbsoluteTime cachedMedia = CFAbsoluteTimeGetCurrent() - start;

	times[0] = uncachedBytes;
	times[1] = cachedBytes;
	times[2] = uncachedReuse;
	times[3] = cachedReuse;
	times[4] = uncachedMedia;
	times[5] = cachedMedia;
}

TGTestOutcome TGChatLayoutHotPathTestRepeatedCallsCostLess(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	CFAbsoluteTime best[6];
	for (NSUInteger attempt = 0; attempt < 7; attempt++) {
		CFAbsoluteTime times[6];
		TGHotPathMeasure(times);
		for (NSUInteger index = 0; index < 6; index++)
			best[index] = attempt == 0 || times[index] < best[index] ? times[index] : best[index];
	}
	CFAbsoluteTime uncachedBytes = best[0];
	CFAbsoluteTime cachedBytes = best[1];
	CFAbsoluteTime uncachedReuse = best[2];
	CFAbsoluteTime cachedReuse = best[3];
	CFAbsoluteTime uncachedMedia = best[4];
	CFAbsoluteTime cachedMedia = best[5];
	fprintf(stdout, "chat_layout_hot_path bytes: uncached %.3f ms, cached %.3f ms\n",
		uncachedBytes * 1000.0, cachedBytes * 1000.0);
	fprintf(stdout, "chat_layout_hot_path reuse: uncached %.3f ms, cached %.3f ms\n",
		uncachedReuse * 1000.0, cachedReuse * 1000.0);
	fprintf(stdout, "chat_layout_hot_path media: uncached %.3f ms, cached %.3f ms\n",
		uncachedMedia * 1000.0, cachedMedia * 1000.0);

	TGTestExpectTrue(&outcome, cachedBytes < uncachedBytes,
		"memoised byte formatting must cost less than formatting on every call");
	TGTestExpectTrue(&outcome, cachedReuse < uncachedReuse,
		"a cell identifier table must cost less than the original comparison chain");
	TGTestExpectTrue(&outcome, cachedMedia < uncachedMedia,
		"a memoised media size must cost less than walking the block on every call");

	return outcome;
}
