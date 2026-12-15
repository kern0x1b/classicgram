#import "tg_storage_kind_name_tests.h"
#import "../../src/Utilities/TGStorageKindName.h"

TGTestOutcome TGStorageKindNameTestNamesEveryFileTypeTheSchemaHas(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	for (NSInteger raw = TDFileTypeKindFileTypeAnimation; raw <= TDFileTypeKindFileTypeWallpaper; raw++) {
		NSString *title = TGStorageFileTypeTitle((TDFileTypeKind)raw);
		TGTestExpectTrue(&outcome, title.length > 0,
				"every file type the schema can report must have a name to show");
		TGTestExpectTrue(&outcome, ![title hasPrefix:@"fileType"],
				"no row may show the schema's own constructor name");
	}

	return outcome;
}

TGTestOutcome TGStorageKindNameTestTitlesEveryFileTypeKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGStorageFileTypeTitle(TDFileTypeKindFileTypePhotoStory) isEqualToString:@"Photos"],
			"a story photo is counted as a photo");
	TGTestExpectTrue(&outcome,
			[TGStorageFileTypeTitle(TDFileTypeKindFileTypeSelfDestructingVoiceNote) isEqualToString:@"Voice Messages"],
			"a self-destructing voice note is counted as a voice message");
	TGTestExpectTrue(&outcome,
			[TGStorageFileTypeTitle(TDFileTypeKindFileTypeNotificationSound) isEqualToString:@"Sounds"],
			"a notification sound is named as a sound");
	TGTestExpectTrue(&outcome,
			[TGStorageFileTypeTitle(TDFileTypeKindUnknown) isEqualToString:@"Other files"],
			"a type this build has never heard of falls back to other files");
	TGTestExpectTrue(&outcome,
			[TGStorageFileTypeTitle(TDFileTypeKindFileTypeSelfDestructingVideo)
				isEqualToString:TGStorageFileTypeTitle(TDFileTypeKindFileTypeVideo)],
			"the Data Usage screen feeds these straight from TDLib, so a self-destructing video "
			"has to read as a video");

	return outcome;
}
