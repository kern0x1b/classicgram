#import "tg_sticker_cover_source_tests.h"
#import "TDFixtures.h"

#import "TDSticker.h"
#import "TDStickerSetInfo.h"
#import "../../src/Screens/Stickers/TGStickerCoverSource.h"

#import <Foundation/Foundation.h>

static NSDictionary *TGStickerCoverSourceTestStickerJSON(NSString *format, long long fileId, long long thumbId) {
	BOOL still = [format isEqualToString:@"stickerFormatWebp"];
	NSMutableDictionary *json = [TDFixtureJSON(@"sticker", @{
		@"id" : @(fileId),
		@"set_id" : @1,
		@"format" : @{@"@type" : format},
		@"sticker" : TDFixtureJSON(@"file", @{
			@"id" : @(fileId),
			@"remote" : TDFixtureJSON(@"remoteFile", @{ @"unique_id" : still ? @"still-unique" : @"video-unique"}),
		}),
	}) mutableCopy];
	if (thumbId > 0)
		json[@"thumbnail"] = TDFixtureJSON(@"thumbnail", @{
			@"width" : @100,
			@"height" : @100,
			@"file" : TDFixtureJSON(@"file", @{
				@"id" : @(thumbId),
				@"remote" : TDFixtureJSON(@"remoteFile", @{
					@"unique_id" : still ? @"still-thumb-unique" : @"video-thumb-unique"}),
			}),
		});
	return json;
}

static TDSticker *TGStickerCoverSourceTestSticker(NSString *format, long long fileId, long long thumbId) {
	return [TDSticker objectWithJSON:TGStickerCoverSourceTestStickerJSON(format, fileId, thumbId)];
}

static TDSticker *TGStickerCoverSourceTestStill(long long fileId) {
	return TGStickerCoverSourceTestSticker(@"stickerFormatWebp", fileId, fileId + 1000);
}

static TDSticker *TGStickerCoverSourceTestVideo(long long fileId, long long thumbId) {
	return TGStickerCoverSourceTestSticker(@"stickerFormatWebm", fileId, thumbId);
}

static TDStickerSetInfo *TGStickerCoverSourceTestSet(long long thumbId, NSArray<NSDictionary *> *covers) {
	NSMutableDictionary *json = [TDFixtureJSON(@"stickerSetInfo", @{
		@"id" : @90,
		@"title" : @"Set",
		@"name" : @"set",
		@"size" : @(covers.count),
		@"covers" : covers,
	}) mutableCopy];
	if (thumbId > 0)
		json[@"thumbnail"] = TDFixtureJSON(@"thumbnail", @{
			@"width" : @100,
			@"height" : @100,
			@"file" : TDFixtureJSON(@"file", @{
				@"id" : @(thumbId),
				@"remote" : TDFixtureJSON(@"remoteFile", @{ @"unique_id" : @"set-thumb-unique"}),
			}),
		});
	return [TDStickerSetInfo objectWithJSON:json];
}

TGTestOutcome TGStickerCoverSourceTestStillStickerUsesItsOwnFile(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStickerCoverSource *source =
		[TGStickerCoverSource sourceForSticker:TGStickerCoverSourceTestStill(7)];
	TGTestExpectEqualInteger(&outcome, source.kind, TGStickerCoverKindSticker,
			"a still sticker is drawn from its own WebP, as it always was");
	TGTestExpectEqualLongLong(&outcome, source.fileId, 7,
			"and from its own file id, not its thumbnail's");

	TGStickerCoverSource *empty = [TGStickerCoverSource sourceForSticker:nil];
	TGTestExpectEqualInteger(&outcome, empty.kind, TGStickerCoverKindNone,
			"nothing at all names no source");

	return outcome;
}

TGTestOutcome TGStickerCoverSourceTestAnimatedAndVideoUseTheirThumbnail(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStickerCoverSource *video =
		[TGStickerCoverSource sourceForSticker:TGStickerCoverSourceTestVideo(11, 12)];
	TGTestExpectEqualInteger(&outcome, video.kind, TGStickerCoverKindThumbnail,
			"a video sticker is drawn from its thumbnail; the whole pack used to be grey "
			"outlines because the webm itself was never decoded for a tile");
	TGTestExpectEqualLongLong(&outcome, video.fileId, 12,
			"the thumbnail's file id is the one to fetch");
	TGTestExpectTrue(&outcome, [video.uniqueId isEqualToString:@"video-thumb-unique"],
			"and the thumbnail's unique id is what the thumbnail cache is keyed by");

	TDSticker *animated = TGStickerCoverSourceTestSticker(@"stickerFormatTgs", 13, 14);
	TGTestExpectEqualInteger(&outcome,
			[TGStickerCoverSource sourceForSticker:animated].kind, TGStickerCoverKindThumbnail,
			"a tgs sticker takes the same path");

	TGStickerCoverSource *none =
		[TGStickerCoverSource sourceForSticker:TGStickerCoverSourceTestVideo(15, 0)];
	TGTestExpectEqualInteger(&outcome, none.kind, TGStickerCoverKindNone,
			"a video sticker with no thumbnail names no source, so the outline stays");

	return outcome;
}

TGTestOutcome TGStickerCoverSourceTestSetPrefersAStillCover(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStickerSetInfo *set = TGStickerCoverSourceTestSet(90, @[
		TGStickerCoverSourceTestStickerJSON(@"stickerFormatWebm", 21, 22),
		TGStickerCoverSourceTestStickerJSON(@"stickerFormatWebp", 23, 1023),
	]);
	TGStickerCoverSource *source = [TGStickerCoverSource sourceForSetInfo:set];
	TGTestExpectEqualInteger(&outcome, source.kind, TGStickerCoverKindSticker,
			"a set with a still cover draws that cover");
	TGTestExpectEqualLongLong(&outcome, source.fileId, 23,
			"even when the still one is not the first cover");

	return outcome;
}

TGTestOutcome TGStickerCoverSourceTestSetFallsBackToThumbnails(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStickerSetInfo *own = TGStickerCoverSourceTestSet(90, @[
		TGStickerCoverSourceTestStickerJSON(@"stickerFormatWebm", 21, 22),
	]);
	TGStickerCoverSource *source = [TGStickerCoverSource sourceForSetInfo:own];
	TGTestExpectEqualInteger(&outcome, source.kind, TGStickerCoverKindThumbnail,
			"a set of video stickers draws a thumbnail rather than the initials avatar");
	TGTestExpectEqualLongLong(&outcome, source.fileId, 90,
			"the set's own thumbnail wins over its covers'");

	TDStickerSetInfo *borrowed = TGStickerCoverSourceTestSet(0, @[
		TGStickerCoverSourceTestStickerJSON(@"stickerFormatWebm", 21, 22),
	]);
	TGStickerCoverSource *fallback = [TGStickerCoverSource sourceForSetInfo:borrowed];
	TGTestExpectEqualLongLong(&outcome, fallback.fileId, 22,
			"a set with no thumbnail of its own borrows its first cover's");

	TDStickerSetInfo *bare = TGStickerCoverSourceTestSet(0, @[]);
	TGTestExpectEqualInteger(&outcome, [TGStickerCoverSource sourceForSetInfo:bare].kind,
		TGStickerCoverKindNone,
		"a set with nothing to draw names no source");

	return outcome;
}
