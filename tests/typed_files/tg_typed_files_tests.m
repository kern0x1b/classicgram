#import "tg_typed_files_tests.h"
#import "TDFile.h"
#import "TDFileType.h"
#import "TDLocalFile.h"
#import "TDRemoteFile.h"
#import "../../src/Wire/Flatten/TGFlattenFiles.h"

static TDFile *TGTypedFilesFixture(void) {
	return [TDFile objectWithJSON:@{
		@"@type" : @"file",
		@"id" : @7,
		@"size" : @100,
		@"expected_size" : @100,
		@"local" : @{
			@"@type" : @"localFile",
			@"path" : @"/tmp/a.jpg",
			@"can_be_downloaded" : @YES,
			@"can_be_deleted" : @YES,
			@"is_downloading_active" : @NO,
			@"is_downloading_completed" : @YES,
			@"download_offset" : @0,
			@"downloaded_prefix_size" : @100,
			@"downloaded_size" : @100,
		},
		@"remote" : @{
			@"@type" : @"remoteFile",
			@"id" : @"remote-7",
			@"unique_id" : @"unique-7",
			@"is_uploading_active" : @NO,
			@"is_uploading_completed" : @YES,
			@"uploaded_size" : @100,
		},
	}];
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

TGTestOutcome TGTypedFilesTestInfoKeepsThePathOfTheDecodedFile(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *info = TGFileInfo(TGTypedFilesFixture().rawJSON);
	TGTestExpectTrue(&outcome, [info[@"path"] isEqualToString:@"/tmp/a.jpg"],
			"the derived file info reads the path from the decoded object's own JSON");
	TGTestExpectTrue(&outcome, [info[@"remoteId"] isEqualToString:@"remote-7"],
			"and the remote identifier");

	return outcome;
}

TGTestOutcome TGTypedFilesTestDecodesFileTypeByName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDFileType *photo = [TDFileType objectWithJSON:@{@"@type" : @"fileTypePhoto"}];
	TGTestExpectTrue(&outcome, photo.kind == TDFileTypeKindFileTypePhoto,
			"a photo type name decodes to the photo file type");

	TDFileType *sticker = [TDFileType objectWithJSON:@{@"@type" : @"fileTypeSticker"}];
	TGTestExpectTrue(&outcome, sticker.kind == TDFileTypeKindFileTypeSticker,
			"a type name that has no shortcut still decodes to its own file type");

	return outcome;
}
