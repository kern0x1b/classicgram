#import "tg_autosave_tests.h"
#import "TDFixtures.h"
#import "../../src/Screens/Chat/TGAutosaveDecision.h"
#import "TDAutosaveSettings.h"
#import "TDAutosaveSettingsException.h"
#import "TDScopeAutosaveSettings.h"

static TDScopeAutosaveSettings *TGAutosaveTestSettings(BOOL photos, BOOL videos, long long maxVideoBytes) {
	return [[TDScopeAutosaveSettings alloc] initWithAutosavePhotos:photos
		autosaveVideos:videos
		maxVideoFileSize:maxVideoBytes];
}

TGTestOutcome TGAutosaveTestCategoryForKindMapsPhotoAndVideoOnly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGAutosaveCategoryForKind(TDMessageContentKindMessagePhoto) isEqualToString:TGAutosaveCategoryPhoto],
			"messagePhoto must map to the photo category");
	TGTestExpectTrue(&outcome,
			[TGAutosaveCategoryForKind(TDMessageContentKindMessageVideo) isEqualToString:TGAutosaveCategoryVideo],
			"messageVideo must map to the video category");
	TGTestExpectTrue(&outcome, TGAutosaveCategoryForKind(TDMessageContentKindMessageVideoNote) == nil,
			"messageVideoNote is not autosave-eligible content");
	TGTestExpectTrue(&outcome, TGAutosaveCategoryForKind(TDMessageContentKindMessageAnimation) == nil,
			"messageAnimation is not autosave-eligible content");
	TGTestExpectTrue(&outcome, TGAutosaveCategoryForKind(TDMessageContentKindMessageDocument) == nil,
			"messageDocument is not autosave-eligible content");

	return outcome;
}

TGTestOutcome TGAutosaveTestNilSettingsAndNilExceptionBlocksSave(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			!TGShouldAutosaveFile(nil, nil, TGAutosaveCategoryPhoto, 500000),
			"settings never loaded yet must not silently start saving to the camera roll");

	return outcome;
}

TGTestOutcome TGAutosaveTestScopePhotosDisabledBlocksPhoto(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDScopeAutosaveSettings *settings = TGAutosaveTestSettings(NO, YES, 10 * 1024 * 1024);
	TGTestExpectTrue(&outcome,
			!TGShouldAutosaveFile(settings, nil, TGAutosaveCategoryPhoto, 1000),
			"photo autosave off for the scope must block a photo");

	return outcome;
}

TGTestOutcome TGAutosaveTestScopePhotosEnabledAllowsPhotoRegardlessOfSize(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDScopeAutosaveSettings *settings = TGAutosaveTestSettings(YES, NO, 0);
	TGTestExpectTrue(&outcome,
			TGShouldAutosaveFile(settings, nil, TGAutosaveCategoryPhoto, 50 * 1024 * 1024),
			"TDLib defines no photo size cap, so a large photo must still be allowed");

	return outcome;
}

TGTestOutcome TGAutosaveTestScopeVideosDisabledBlocksVideo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDScopeAutosaveSettings *settings = TGAutosaveTestSettings(YES, NO, 10 * 1024 * 1024);
	TGTestExpectTrue(&outcome,
			!TGShouldAutosaveFile(settings, nil, TGAutosaveCategoryVideo, 1000),
			"video autosave off for the scope must block a video");

	return outcome;
}

TGTestOutcome TGAutosaveTestVideoUnderCapIsAllowed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDScopeAutosaveSettings *settings = TGAutosaveTestSettings(YES, YES, 10 * 1024 * 1024);
	TGTestExpectTrue(&outcome,
			TGShouldAutosaveFile(settings, nil, TGAutosaveCategoryVideo, 5 * 1024 * 1024),
			"a video under the cap must be allowed");

	return outcome;
}

TGTestOutcome TGAutosaveTestVideoOverCapIsBlocked(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDScopeAutosaveSettings *settings = TGAutosaveTestSettings(YES, YES, 10 * 1024 * 1024);
	TGTestExpectTrue(&outcome,
			!TGShouldAutosaveFile(settings, nil, TGAutosaveCategoryVideo, 20 * 1024 * 1024),
			"a video over the cap must be blocked");

	return outcome;
}

TGTestOutcome TGAutosaveTestZeroCapFallsBackToTenMegabyteDefault(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDScopeAutosaveSettings *settings = TGAutosaveTestSettings(YES, YES, 0);
	TGTestExpectTrue(&outcome,
			TGShouldAutosaveFile(settings, nil, TGAutosaveCategoryVideo, 5 * 1024 * 1024),
			"an unset cap must fall back to the same 10 MB default the settings screen uses");
	TGTestExpectTrue(&outcome,
			!TGShouldAutosaveFile(settings, nil, TGAutosaveCategoryVideo, 20 * 1024 * 1024),
			"the 10 MB fallback must still block a file larger than that");

	return outcome;
}

TGTestOutcome TGAutosaveTestChatExceptionOverridesScopeSettings(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDScopeAutosaveSettings *scopeSettings = TGAutosaveTestSettings(YES, YES, 10 * 1024 * 1024);
	TDScopeAutosaveSettings *exception = TGAutosaveTestSettings(NO, NO, 0);
	TGTestExpectTrue(&outcome,
			!TGShouldAutosaveFile(scopeSettings, exception, TGAutosaveCategoryPhoto, 1000),
			"a per-chat exception must override the scope default, not merge with it");

	return outcome;
}

TGTestOutcome TGAutosaveTestNilExceptionFallsBackToScopeSettings(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDScopeAutosaveSettings *scopeSettings = TGAutosaveTestSettings(YES, YES, 10 * 1024 * 1024);
	TGTestExpectTrue(&outcome,
			TGShouldAutosaveFile(scopeSettings, nil, TGAutosaveCategoryPhoto, 1000),
			"with no exception for this chat, the scope default must apply");

	return outcome;
}

TGTestOutcome TGAutosaveTestDecodesScopesAndExceptions(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutosaveSettings *settings = [TDAutosaveSettings objectWithJSON:TDFixtureJSON(@"autosaveSettings", @{
		@"private_chat_settings" : TDFixtureJSON(@"scopeAutosaveSettings", @{ @"autosave_photos" : @YES,
			@"autosave_videos" : @NO, @"max_video_file_size" : @(5242880)}),
		@"group_settings" : TDFixtureJSON(@"scopeAutosaveSettings", @{ @"autosave_photos" : @NO,
			@"autosave_videos" : @NO, @"max_video_file_size" : @(0)}),
		@"channel_settings" : TDFixtureJSON(@"scopeAutosaveSettings", @{ @"autosave_photos" : @NO,
			@"autosave_videos" : @YES, @"max_video_file_size" : @(20971520)}),
		@"exceptions" : @[
			TDFixtureJSON(@"autosaveSettingsException", @{ @"chat_id" : @(42),
				@"settings" : TDFixtureJSON(@"scopeAutosaveSettings", @{ @"autosave_photos" : @NO,
					@"autosave_videos" : @YES, @"max_video_file_size" : @(1048576)})}),
		],
	})];
	TGTestExpectTrue(&outcome, settings != nil, "a well-formed autosaveSettings object must decode");
	TGTestExpectTrue(&outcome, settings.privateChatSettings.autosavePhotos,
			"the private chat scope must decode its photo switch");
	TGTestExpectEqualLongLong(&outcome, settings.privateChatSettings.maxVideoFileSize, 5242880,
			"the private chat scope must decode its video cap");
	TGTestExpectTrue(&outcome, settings.groupSettings.autosavePhotos == NO,
			"the group scope must decode its own switches, not the private ones");
	TGTestExpectEqualInteger(&outcome, settings.exceptions.count, 1,
			"every exception in the array must decode");
	TGTestExpectEqualLongLong(&outcome, settings.exceptions[0].chatId, 42,
			"an exception must decode its chat identifier exactly");

	return outcome;
}

TGTestOutcome TGAutosaveTestDecodedExceptionOverridesDecodedScope(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutosaveSettings *settings = [TDAutosaveSettings objectWithJSON:TDFixtureJSON(@"autosaveSettings", @{
		@"private_chat_settings" : TDFixtureJSON(@"scopeAutosaveSettings", @{ @"autosave_photos" : @YES,
			@"autosave_videos" : @NO, @"max_video_file_size" : @(0)}),
		@"group_settings" : TDFixtureJSON(@"scopeAutosaveSettings", @{ @"autosave_photos" : @NO,
			@"autosave_videos" : @NO, @"max_video_file_size" : @(0)}),
		@"channel_settings" : TDFixtureJSON(@"scopeAutosaveSettings", @{ @"autosave_photos" : @NO,
			@"autosave_videos" : @NO, @"max_video_file_size" : @(0)}),
		@"exceptions" : @[
			TDFixtureJSON(@"autosaveSettingsException", @{ @"chat_id" : @(42),
				@"settings" : TDFixtureJSON(@"scopeAutosaveSettings", @{ @"autosave_photos" : @NO,
					@"autosave_videos" : @NO, @"max_video_file_size" : @(0)})}),
		],
	})];
	TDScopeAutosaveSettings *exception = settings.exceptions[0].settings;
	TGTestExpectTrue(&outcome,
			!TGShouldAutosaveFile(settings.privateChatSettings, exception, TGAutosaveCategoryPhoto, 1000),
			"a decoded per-chat exception must override the decoded scope default");
	TGTestExpectTrue(&outcome,
			TGShouldAutosaveFile(settings.privateChatSettings, nil, TGAutosaveCategoryPhoto, 1000),
			"without the exception the decoded private scope must still allow the photo");

	return outcome;
}
