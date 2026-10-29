#import "tg_flatten_files_tests.h"
#import "../../src/Wire/Flatten/TGFlattenFiles.h"
#import "TDLib.h"
#import <Foundation/Foundation.h>

static TDPhotoSize *TGFlattenFilesTestPhotoSize(int32_t fileId, int32_t width) {
	return [TDPhotoSize objectWithJSON:@{@"@type" : @"photoSize",
		@"type" : @"s",
		@"width" : @(width),
		@"height" : @(width),
		@"photo" : @{@"@type" : @"file", @"id" : @(fileId)}}];
}

TGTestOutcome TGFlattenFilesTestBase64DecodeValidInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSData *decoded = TGFilesDataFromBase64(@"SGVsbG8=");
	NSData *expected = [@"Hello" dataUsingEncoding:NSUTF8StringEncoding];

	TGTestExpectTrue(&outcome, [decoded isEqualToData:expected],
			"a well-formed base64 string with trailing '=' padding must decode to its exact original bytes");

	NSData *unpadded = TGFilesDataFromBase64(@"TWFu");
	NSData *expectedUnpadded = [@"Man" dataUsingEncoding:NSUTF8StringEncoding];
	TGTestExpectTrue(&outcome, [unpadded isEqualToData:expectedUnpadded],
			"a padding-free base64 string must decode to its exact original bytes");

	return outcome;
}

TGTestOutcome TGFlattenFilesTestBase64DecodeEmptyInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGFilesDataFromBase64(@"") == nil,
			"an empty string must decode to nil, not an empty NSData or a crash - this differs from TGMCBase64, "
			"which returns an empty NSData for empty input instead of nil");
	TGTestExpectTrue(&outcome, TGFilesDataFromBase64(nil) == nil,
			"a nil value must decode to nil, not crash");
	TGTestExpectTrue(&outcome, TGFilesDataFromBase64(@42) == nil,
			"a non-string value must decode to nil, not crash");

	return outcome;
}

TGTestOutcome TGFlattenFilesTestBase64DecodeMalformedInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGFilesDataFromBase64(@"!!!@@@") == nil,
			"a string with no valid base64 characters at all must decode to nil, not "
			"TGMCBase64's empty-NSData result for the same input");

	NSData *decoded = TGFilesDataFromBase64(@"SGVs bG8=");
	NSData *expected = [@"Hello" dataUsingEncoding:NSUTF8StringEncoding];
	TGTestExpectTrue(&outcome, [decoded isEqualToData:expected],
			"stray non-alphabet characters embedded in an otherwise valid string must be skipped, not corrupt the result");

	return outcome;
}

TGTestOutcome TGFlattenFilesTestBestPhotoSizeInSizesForWidthScalePicksSmallestSizeAtOrAboveWanted(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *sizes = @[
		TGFlattenFilesTestPhotoSize(1, 100),
		TGFlattenFilesTestPhotoSize(2, 320),
		TGFlattenFilesTestPhotoSize(3, 800),
	];

	TDPhotoSize *chosen = TGBestPhotoSizeForWidthScale(sizes, 300, 1);

	TGTestExpectTrue(&outcome, chosen != nil, "a non-empty sizes array must produce a chosen size, not nil");
	TGTestExpectEqualInteger(&outcome, chosen.photo.identifier, 2,
		"the smallest size whose width is still >= the wanted width (300) must be chosen over both the "
		"too-small 100-wide entry and the needlessly large 800-wide entry");
	TGTestExpectEqualInteger(&outcome, chosen.width, 320,
		"the chosen size's width must be the width of the picked entry");

	return outcome;
}

TGTestOutcome TGFlattenFilesTestBestPhotoSizeInSizesForWidthScaleFallsBackToLargestWhenNoneAreBigEnough(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *sizes = @[
		TGFlattenFilesTestPhotoSize(1, 100),
		TGFlattenFilesTestPhotoSize(2, 320),
	];

	TDPhotoSize *chosen = TGBestPhotoSizeForWidthScale(sizes, 2000, 2);

	TGTestExpectTrue(&outcome, chosen != nil,
			"even when no size reaches the wanted width, the largest available size must still be returned");
	TGTestExpectEqualInteger(&outcome, chosen.photo.identifier, 2,
		"the largest size (320 wide) must be the fallback when the wanted width (4000 at scale 2) exceeds everything");

	return outcome;
}

TGTestOutcome TGFlattenFilesTestBestPhotoSizeInSizesForWidthScaleHandlesEmptyArray(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGBestPhotoSizeForWidthScale(@[], 300, 1) == nil,
		"an empty sizes array must produce nil, not crash");
	TGTestExpectTrue(&outcome, TGBestPhotoSizeForWidthScale(nil, 300, 1) == nil,
		"a nil sizes value must produce nil, not crash");

	return outcome;
}

TGTestOutcome TGFlattenFilesTestBestPhotoSizeInSizesForWidthScaleHandlesSingleEntry(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *sizes = @[ TGFlattenFilesTestPhotoSize(9, 480) ];

	TDPhotoSize *smallWanted = TGBestPhotoSizeForWidthScale(sizes, 100, 1);
	TDPhotoSize *largeWanted = TGBestPhotoSizeForWidthScale(sizes, 5000, 1);

	TGTestExpectTrue(&outcome, smallWanted != nil && largeWanted != nil,
			"a single-entry sizes array must always produce that one entry, regardless of the wanted width");
	TGTestExpectEqualInteger(&outcome, smallWanted.photo.identifier, 9,
		"the single entry must be chosen when the wanted width is well below it");
	TGTestExpectEqualInteger(&outcome, largeWanted.photo.identifier, 9,
		"the single entry must also be the fallback when the wanted width is well above it");

	return outcome;
}

TGTestOutcome TGFlattenFilesTestDecodableThumbnailAcceptsJpegAndPng(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDThumbnail *jpeg = [TDThumbnail objectWithJSON:@{
		@"@type" : @"thumbnail",
		@"format" : @{@"@type" : @"thumbnailFormatJpeg"},
		@"file" : @{@"@type" : @"file", @"id" : @30},
		@"width" : @90,
		@"height" : @90,
	}];
	TDThumbnail *png = [TDThumbnail objectWithJSON:@{
		@"@type" : @"thumbnail",
		@"format" : @{@"@type" : @"thumbnailFormatPng"},
		@"file" : @{@"@type" : @"file", @"id" : @31},
		@"width" : @90,
		@"height" : @90,
	}];

	TGTestExpectEqualInteger(&outcome, TGDecodableThumbnailFile(jpeg).identifier, 30,
		"a thumbnailFormatJpeg thumbnail must be decodable, and its file must be the thumbnail's file");
	TGTestExpectEqualInteger(&outcome, TGDecodableThumbnailFile(png).identifier, 31,
		"a thumbnailFormatPng thumbnail must also be decodable");

	return outcome;
}

TGTestOutcome TGFlattenFilesTestDecodableThumbnailRejectsUnsupportedFormat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDThumbnail *webp = [TDThumbnail objectWithJSON:@{
		@"@type" : @"thumbnail",
		@"format" : @{@"@type" : @"thumbnailFormatWebp"},
		@"file" : @{@"@type" : @"file", @"id" : @32},
	}];

	TGTestExpectTrue(&outcome, TGDecodableThumbnailFile(webp) == nil,
		"a thumbnail whose format isn't jpeg or png must not be reported as decodable, since the client "
		"cannot render it directly");

	return outcome;
}

TGTestOutcome TGFlattenFilesTestDecodableThumbnailReturnsNilForMissingFile(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDThumbnail *noFile = [TDThumbnail objectWithJSON:@{
		@"@type" : @"thumbnail",
		@"format" : @{@"@type" : @"thumbnailFormatJpeg"},
	}];

	TGTestExpectTrue(&outcome, TGDecodableThumbnailFile(noFile) == nil,
		"a thumbnail with a supported format but no file object must compose to nil, not crash");
	TGTestExpectTrue(&outcome, TGDecodableThumbnailFile(nil) == nil,
		"a nil thumbnail must compose to nil, not crash");

	return outcome;
}
