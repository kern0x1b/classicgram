#import "tg_gifs_tests.h"
#import "TDFixtures.h"
#import "TDAnimation.h"
#import "TDFile.h"
#import "TDMinithumbnail.h"
#import "../../src/TDLibClient/TGGifDerivation.h"

static NSDictionary *TGGifsTestThumbnail(NSString *formatType) {
	return TDFixtureJSON(@"thumbnail", @{
		@"format" : @{@"@type" : formatType},
		@"width" : @160,
		@"height" : @90,
		@"file" : TDFixtureJSON(@"file", @{
			@"id" : @2002,
			@"size" : @0,
			@"expected_size" : @0,
			@"remote" : TDFixtureJSON(@"remoteFile", @{ @"id" : @"CCC", @"unique_id" : @"CCCDDD"}),
		}),
	});
}

static TDAnimation *TGGifsTestAnimation(NSDictionary *thumbnail) {
	NSMutableDictionary *json = [TDFixtureJSON(@"animation", @{
		@"duration" : @3,
		@"width" : @480,
		@"height" : @360,
		@"file_name" : @"funny.webm",
		@"mime_type" : @"video/webm",
		@"animation" : TDFixtureJSON(@"file", @{
			@"id" : @1001,
			@"size" : @0,
			@"expected_size" : @0,
			@"remote" : TDFixtureJSON(@"remoteFile", @{ @"id" : @"AAA", @"unique_id" : @"AAABBB"}),
		}),
	}) mutableCopy];
	if (thumbnail)
		json[@"thumbnail"] = thumbnail;
	return [TDAnimation objectWithJSON:json];
}

TGTestOutcome TGGifsTestWebmPreviewIsSuppressed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAnimation *animation = TGGifsTestAnimation(TGGifsTestThumbnail(@"thumbnailFormatWebm"));

	TGTestExpectTrue(&outcome, TGGifPreviewFile(animation) == nil,
		"a webm thumbnail must not be offered as a preview file");
	TGTestExpectTrue(&outcome, TGGifPreviewIsVideo(animation),
		"thumbnailFormatWebm must be reported as a video-format preview");
	TGTestExpectTrue(&outcome, [TGGifPreviewUniqueId(animation) isEqualToString:@"CCCDDD"],
		"suppressing the preview file must not erase the thumbnail's own unique id");

	return outcome;
}

TGTestOutcome TGGifsTestTgsPreviewIsSuppressed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAnimation *animation = TGGifsTestAnimation(TGGifsTestThumbnail(@"thumbnailFormatTgs"));

	TGTestExpectTrue(&outcome, TGGifPreviewFile(animation) == nil,
		"a tgs thumbnail must not be offered as a preview file");
	TGTestExpectTrue(&outcome, !TGGifPreviewIsVideo(animation),
		"thumbnailFormatTgs must not be reported as a video-format preview");
	TGTestExpectTrue(&outcome, [TGGifPreviewUniqueId(animation) isEqualToString:@"CCCDDD"],
		"suppressing the preview file must not erase the thumbnail's own unique id");

	return outcome;
}

TGTestOutcome TGGifsTestMpeg4PreviewKeepsFileAndReportsVideo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAnimation *animation = TGGifsTestAnimation(TGGifsTestThumbnail(@"thumbnailFormatMpeg4"));

	TGTestExpectEqualLongLong(&outcome, TGGifPreviewFile(animation).identifier, 2002,
		"an mpeg4 thumbnail must keep its file, unlike webm and tgs");
	TGTestExpectTrue(&outcome, TGGifPreviewIsVideo(animation),
		"thumbnailFormatMpeg4 must be reported as a video-format preview");
	TGTestExpectTrue(&outcome, [TGGifPreviewUniqueId(animation) isEqualToString:@"CCCDDD"],
		"an mpeg4 preview must carry the thumbnail's unique id");

	return outcome;
}

TGTestOutcome TGGifsTestMissingThumbnailHasNoPreview(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAnimation *animation = TGGifsTestAnimation(nil);

	TGTestExpectTrue(&outcome, TGGifPreviewFile(animation) == nil,
		"an animation with no thumbnail must have no preview file");
	TGTestExpectTrue(&outcome, !TGGifPreviewIsVideo(animation),
		"a missing thumbnail must not be reported as a video-format preview");
	TGTestExpectTrue(&outcome, [TGGifPreviewUniqueId(animation) isEqualToString:@""],
		"a missing thumbnail must give an empty unique id, not nil");
	TGTestExpectEqualLongLong(&outcome, animation.animation.identifier, 1001,
		"a missing thumbnail must not prevent the main file from being read");

	return outcome;
}

TGTestOutcome TGGifsTestMinithumbnailDecodesBase64Data(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *json = [TDFixtureJSON(@"animation", @{
		@"duration" : @1,
		@"width" : @16,
		@"height" : @16,
		@"file_name" : @"blur.mp4",
		@"mime_type" : @"video/mp4",
		@"minithumbnail" : TDFixtureJSON(@"minithumbnail", @{ @"width" : @4, @"height" : @4, @"data" : @"AQID"}),
		@"animation" : TDFixtureJSON(@"file", @{ @"id" : @1001, @"size" : @0, @"expected_size" : @0}),
	}) mutableCopy];
	TDAnimation *animation = [TDAnimation objectWithJSON:json];

	TGTestExpectEqualInteger(&outcome, animation.minithumbnail.data.length, 3,
		"the minithumbnail's base64 data decodes to its bytes");
	TGTestExpectEqualInteger(&outcome, animation.minithumbnail.width, 4,
		"the minithumbnail keeps its width");

	return outcome;
}
