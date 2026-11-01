#import "tg_typed_files_tests.h"
#import "TDFixtures.h"
#import "TDFile.h"
#import "TDFileType.h"
#import "TDLocalFile.h"
#import "TDRemoteFile.h"
#import "TGFileState.h"

static TDFile *TGTypedFilesFixture(void) {
	return [TDFile objectWithJSON:TDFixtureJSON(@"file", @{
		@"id" : @7,
		@"size" : @100,
		@"expected_size" : @100,
		@"local" : TDFixtureJSON(@"localFile", @{
			@"path" : @"/tmp/a.jpg",
			@"can_be_downloaded" : @YES,
			@"can_be_deleted" : @YES,
			@"is_downloading_active" : @NO,
			@"is_downloading_completed" : @YES,
			@"download_offset" : @0,
			@"downloaded_prefix_size" : @100,
			@"downloaded_size" : @100,
		}),
		@"remote" : TDFixtureJSON(@"remoteFile", @{
			@"id" : @"remote-7",
			@"unique_id" : @"unique-7",
			@"is_uploading_active" : @NO,
			@"is_uploading_completed" : @YES,
			@"uploaded_size" : @100,
		}),
	})];
}

TGTestOutcome TGTypedFilesTestDecodesLocalStateOfAFile(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDFile *file = TGTypedFilesFixture();
	TGTestExpectEqualInteger(&outcome, file.identifier, 7,"the file id is read as an int32");
	TGTestExpectTrue(&outcome, [file.local.path isEqualToString:@"/tmp/a.jpg"],
			"the local path is typed on the nested local file");
	TGTestExpectTrue(&outcome, file.local.isDownloadingCompleted,
			"a completed download is read as completed");
	TGTestExpectEqualLongLong(&outcome, file.local.downloadedPrefixSize, 100,
			"the downloaded prefix size is read as an int64");
	TGTestExpectTrue(&outcome, [file.remote.identifier isEqualToString:@"remote-7"],
			"the remote identifier is typed on the nested remote file");

	return outcome;
}

TGTestOutcome TGTypedFilesTestDecodesFileTypeByName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDFileType *photo = [TDFileType objectWithJSON:TDFixtureJSON(@"fileTypePhoto", @{})];
	TGTestExpectTrue(&outcome, photo.kind == TDFileTypeKindFileTypePhoto,
			"a photo type name decodes to the photo file type");

	TDFileType *sticker = [TDFileType objectWithJSON:TDFixtureJSON(@"fileTypeSticker", @{})];
	TGTestExpectTrue(&outcome, sticker.kind == TDFileTypeKindFileTypeSticker,
			"a type name that has no shortcut still decodes to its own file type");

	return outcome;
}

TGTestOutcome TGTypedFilesTestFileStateFlattensFullFile(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDFile *file = [TDFile objectWithJSON:TDFixtureJSON(@"file", @{
		@"id" : @17,
		@"size" : @2048,
		@"expected_size" : @4096,
		@"local" : TDFixtureJSON(@"localFile", @{
			@"path" : @"/tmp/cache/17.jpg",
			@"downloaded_size" : @2048,
			@"is_downloading_completed" : @YES,
			@"is_downloading_active" : @NO,
		}),
	})];
	TGFileState *state = [TGFileState stateOfFile:file];

	TGTestExpectEqualLongLong(&outcome, state.fileId, 17, "fileId must round-trip from the file id");
	TGTestExpectEqualLongLong(&outcome, state.size, 2048, "size must be taken from size when it is positive");
	TGTestExpectEqualLongLong(&outcome, state.downloaded, 2048, "downloaded must round-trip from local.downloaded_size");
	TGTestExpectTrue(&outcome, state.complete, "complete must round-trip from local.is_downloading_completed");
	TGTestExpectTrue(&outcome, !state.active, "active must round-trip from local.is_downloading_active");
	TGTestExpectTrue(&outcome, [state.path isEqualToString:@"/tmp/cache/17.jpg"], "path must round-trip from local.path");

	return outcome;
}

TGTestOutcome TGTypedFilesTestFileStateFallsBackToExpectedSizeWhenSizeIsZero(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDFile *file = [TDFile objectWithJSON:TDFixtureJSON(@"file", @{
		@"id" : @5,
		@"size" : @0,
		@"expected_size" : @9999,
	})];

	TGTestExpectEqualLongLong(&outcome, [TGFileState stateOfFile:file].size, 9999,
			"a non-positive size must fall back to expected_size");

	return outcome;
}

TGTestOutcome TGTypedFilesTestFileStateDefaultsWhenLocalFileIsAbsent(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDFile *file = [TDFile objectWithJSON:TDFixtureJSON(@"file", @{@"id" : @4})];
	TGFileState *state = [TGFileState stateOfFile:file];

	TGTestExpectEqualLongLong(&outcome, state.fileId, 4, "fileId must round-trip even when local is absent");
	TGTestExpectEqualLongLong(&outcome, state.downloaded, 0, "an absent local file must default downloaded to 0");
	TGTestExpectTrue(&outcome, !state.complete, "an absent local file must default complete to NO");
	TGTestExpectTrue(&outcome, !state.active, "an absent local file must default active to NO");
	TGTestExpectTrue(&outcome, [state.path isEqualToString:@""], "an absent local file must default path to an empty string");

	return outcome;
}

TGTestOutcome TGTypedFilesTestFileStateOfNilFileIsNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGFileState stateOfFile:nil] == nil,
			"a nil file must give no state and must not crash");

	return outcome;
}

TGTestOutcome TGTypedFilesTestFileStateEqualityFollowsFields(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGFileState *first = [TGFileState stateOfFile:TGTypedFilesFixture()];
	TGFileState *same = [TGFileState stateOfFile:TGTypedFilesFixture()];
	TDFile *partial = [TDFile objectWithJSON:TDFixtureJSON(@"file", @{
		@"id" : @7,
		@"size" : @100,
		@"local" : TDFixtureJSON(@"localFile", @{
			@"path" : @"/tmp/a.jpg",
			@"downloaded_size" : @50,
		}),
	})];

	TGTestExpectTrue(&outcome, [first isEqualToFileState:same],
			"two states of the same file must compare equal, so no change notification is posted");
	TGTestExpectTrue(&outcome, ![first isEqualToFileState:[TGFileState stateOfFile:partial]],
			"a state with a different downloaded size must not compare equal");
	TGTestExpectTrue(&outcome, ![first isEqualToFileState:nil], "a state must not compare equal to nil");

	return outcome;
}
