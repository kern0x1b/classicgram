#import "tg_storage_kind_name_tests.h"
#import "../../src/Utilities/TGStorageKindName.h"

TGTestOutcome TGStorageKindNameTestNamesEveryFileTypeTheSchemaHas(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *schemaTypes = @[
		@"fileTypeNone", @"fileTypeAnimation", @"fileTypeAudio", @"fileTypeDocument",
		@"fileTypeLivePhotoVideo", @"fileTypeNotificationSound", @"fileTypePhoto",
		@"fileTypePhotoStory", @"fileTypeProfilePhoto", @"fileTypeSecret",
		@"fileTypeSecretThumbnail", @"fileTypeSecure", @"fileTypeSelfDestructingLivePhotoVideo",
		@"fileTypeSelfDestructingPhoto", @"fileTypeSelfDestructingVideo",
		@"fileTypeSelfDestructingVideoNote", @"fileTypeSelfDestructingVoiceNote",
		@"fileTypeSticker", @"fileTypeThumbnail", @"fileTypeUnknown", @"fileTypeVideo",
		@"fileTypeVideoNote", @"fileTypeVideoStory", @"fileTypeVoiceNote", @"fileTypeWallpaper",
	];

	for (NSString *name in schemaTypes) {
		TDFileType *type = [TDFileType objectWithJSON:@{@"@type" : name}];
		TGTestExpectTrue(&outcome, type != nil && !type.isUnknown,
				"every file type the schema can report must decode to a kind");
		NSString *title = TGStorageFileTypeTitle(type.kind);
		TGTestExpectTrue(&outcome, title.length > 0,
				"every file type the schema can report must have a name to show");
		TGTestExpectTrue(&outcome, ![title hasPrefix:@"fileType"] &&
					![title isEqualToString:[name substringFromIndex:8]],
				"no row may show the schema's own constructor name");
	}

	TGTestExpectTrue(&outcome,
			[TGStorageFileTypeTitle(TDFileTypeKindFileTypePhotoStory) isEqualToString:@"Photos"],
			"a story photo is counted as a photo");
	TGTestExpectTrue(&outcome,
			[TGStorageFileTypeTitle(TDFileTypeKindFileTypeSelfDestructingVoiceNote)
				isEqualToString:@"Voice Messages"],
			"a self-destructing voice note is counted as a voice message");
	TGTestExpectTrue(&outcome,
			[TGStorageFileTypeTitle(TDFileTypeKindFileTypeNotificationSound) isEqualToString:@"Sounds"],
			"a notification sound is named as a sound");
	TGTestExpectTrue(&outcome,
			[TGStorageFileTypeTitle(TDFileTypeKindFileTypeUnknown) isEqualToString:@"Other files"],
			"a type this build has never heard of falls back to other files");

	return outcome;
}

TGTestOutcome TGStorageKindNameTestTitlesEveryFileTypeKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	for (NSInteger raw = TDFileTypeKindFileTypeAnimation; raw <= TDFileTypeKindFileTypeWallpaper; raw++) {
		NSString *title = TGStorageFileTypeTitle((TDFileTypeKind)raw);
		TGTestExpectTrue(&outcome, title.length > 0 && ![title hasPrefix:@"fileType"],
				"every file type kind the schema has is titled, and never with its wire spelling");
	}
	TGTestExpectTrue(&outcome, [TGStorageFileTypeTitle(TDFileTypeKindUnknown) isEqualToString:@"Other files"],
			"a kind this build cannot name is titled as other files");
	TGTestExpectTrue(&outcome,
			[TGStorageFileTypeTitle(TDFileTypeKindFileTypeSelfDestructingVideo)
				isEqualToString:TGStorageFileTypeTitle(TDFileTypeKindFileTypeVideo)],
			"a self-destructing video is titled as a video");

	return outcome;
}
