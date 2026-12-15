#import "tg_auto_download_tests.h"
#import "TDFixtures.h"
#import "../../src/Screens/Chat/TGAutoDownloadDecision.h"
#import "../../src/Utilities/TGAutoDownloadDraft.h"
#import "../../src/Utilities/TGAutoDownloadSettings.h"
#import "TDAutoDownloadSettings.h"
#import "TDAutoDownloadSettingsPresets.h"
#import "TDError.h"
#import "TDNetworkType.h"

static TDAutoDownloadSettings *TGAutoDownloadTestSettings(BOOL enabled, int32_t photo, int64_t video, int64_t other) {
	return [[TDAutoDownloadSettings alloc] initWithIsAutoDownloadEnabled:enabled
		maxPhotoFileSize:photo
		maxVideoFileSize:video
		maxOtherFileSize:other
		videoUploadBitrate:0
		preloadLargeVideos:NO
		preloadNextAudio:NO
		preloadStories:NO
		useLessDataForCalls:NO];
}

static NSDictionary *TGAutoDownloadTestLegacyEntry(void) {
	return @{
		@"enabled" : @YES,
		@"maxPhotoSize" : @1048576,
		@"maxVideoSize" : @10485760,
		@"maxOtherSize" : @3145728,
		@"videoUploadBitrate" : @900,
		@"preloadLargeVideos" : @YES,
		@"preloadNextAudio" : @NO,
		@"preloadStories" : @YES,
		@"useLessDataForCalls" : @NO,
	};
}

TGTestOutcome TGAutoDownloadTestCategoryForKindMapsPhotoVideoAndOthers(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGAutoDownloadCategoryForKind(TDMessageContentKindMessagePhoto) isEqualToString:TGAutoDownloadCategoryPhoto],
			"messagePhoto must map to the photo category");
	TGTestExpectTrue(&outcome,
			[TGAutoDownloadCategoryForKind(TDMessageContentKindMessageVideo) isEqualToString:TGAutoDownloadCategoryVideo],
			"messageVideo must map to the video category");
	TGTestExpectTrue(&outcome,
			[TGAutoDownloadCategoryForKind(TDMessageContentKindMessageVideoNote) isEqualToString:TGAutoDownloadCategoryVideo],
			"messageVideoNote must map to the video category");
	TGTestExpectTrue(&outcome,
			[TGAutoDownloadCategoryForKind(TDMessageContentKindMessageAnimation) isEqualToString:TGAutoDownloadCategoryOther],
			"messageAnimation must map to the other category, same as any file");
	TGTestExpectTrue(&outcome,
			[TGAutoDownloadCategoryForKind(TDMessageContentKindMessageSticker) isEqualToString:TGAutoDownloadCategoryOther],
			"messageSticker must map to the other category");
	TGTestExpectTrue(&outcome,
			[TGAutoDownloadCategoryForKind(TDMessageContentKindMessageAnimatedEmoji) isEqualToString:TGAutoDownloadCategoryOther],
			"messageAnimatedEmoji must map to the other category");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestNilSettingsAllowsDownload(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			TGShouldAutoDownloadFile(nil, TGAutoDownloadCategoryPhoto, 500000),
			"missing settings must not block a download that used to happen unconditionally");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestDisabledSettingsBlocksDownload(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutoDownloadSettings *settings = TGAutoDownloadTestSettings(NO, 5242880, 10485760, 3145728);
	TGTestExpectTrue(&outcome,
			!TGShouldAutoDownloadFile(settings, TGAutoDownloadCategoryPhoto, 1000),
			"auto-download disabled for the network must block every category");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestZeroCapBlocksDownloadEvenWhenEnabled(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutoDownloadSettings *settings = TGAutoDownloadTestSettings(YES, 0, 10485760, 3145728);
	TGTestExpectTrue(&outcome,
			!TGShouldAutoDownloadFile(settings, TGAutoDownloadCategoryPhoto, 1000),
			"a zero cap for a category means off, even with the master switch enabled");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestFileOverCapIsBlocked(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutoDownloadSettings *settings = TGAutoDownloadTestSettings(YES, 1048576, 10485760, 3145728);
	TGTestExpectTrue(&outcome,
			!TGShouldAutoDownloadFile(settings, TGAutoDownloadCategoryPhoto, 2097152),
			"a photo larger than the photo cap must be blocked");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestFileUnderCapIsAllowed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutoDownloadSettings *settings = TGAutoDownloadTestSettings(YES, 1048576, 10485760, 3145728);
	TGTestExpectTrue(&outcome,
			TGShouldAutoDownloadFile(settings, TGAutoDownloadCategoryVideo, 5242880),
			"a video under the video cap must be allowed");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestUnknownFileSizeIsAllowedWhenEnabled(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutoDownloadSettings *settings = TGAutoDownloadTestSettings(YES, 1048576, 10485760, 3145728);
	TGTestExpectTrue(&outcome,
			TGShouldAutoDownloadFile(settings, TGAutoDownloadCategoryOther, 0),
			"a file whose size is not yet known must not be blocked purely for that reason");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestMergeForMobileTakesTheMostRestrictiveOfEachField(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutoDownloadSettings *mobile = TGAutoDownloadTestSettings(YES, 5242880, 10485760, 3145728);
	TDAutoDownloadSettings *roaming = TGAutoDownloadTestSettings(NO, 1048576, 20971520, 1048576);
	TDAutoDownloadSettings *merged = TGAutoDownloadSettingsMergedForMobile(mobile, roaming);

	TGTestExpectTrue(&outcome, !merged.isAutoDownloadEnabled,
			"roaming disabled must still disable the merged mobile bucket");
	TGTestExpectEqualLongLong(&outcome, merged.maxPhotoFileSize, 1048576,
			"the smaller of the two photo caps must win");
	TGTestExpectEqualLongLong(&outcome, merged.maxVideoFileSize, 10485760,
			"the smaller of the two video caps must win");
	TGTestExpectEqualLongLong(&outcome, merged.maxOtherFileSize, 1048576,
			"the smaller of the two other caps must win");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestMergeForMobileFallsBackToWhicheverBucketExists(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutoDownloadSettings *mobile = TGAutoDownloadTestSettings(YES, 5242880, 10485760, 3145728);
	TDAutoDownloadSettings *merged = TGAutoDownloadSettingsMergedForMobile(mobile, nil);
	TGTestExpectTrue(&outcome, merged == mobile,
			"with no roaming settings stored yet, the mobile bucket alone must be used");

	TDAutoDownloadSettings *roaming = TGAutoDownloadTestSettings(NO, 1048576, 20971520, 1048576);
	TDAutoDownloadSettings *mergedOther = TGAutoDownloadSettingsMergedForMobile(nil, roaming);
	TGTestExpectTrue(&outcome, mergedOther == roaming,
			"with no mobile settings stored yet, the roaming bucket alone must be used");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestTypedJSONRoundTripsEveryField(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutoDownloadSettings *settings = [[TDAutoDownloadSettings alloc] initWithIsAutoDownloadEnabled:YES
		maxPhotoFileSize:1048576
		maxVideoFileSize:10485760
		maxOtherFileSize:3145728
		videoUploadBitrate:900
		preloadLargeVideos:YES
		preloadNextAudio:NO
		preloadStories:YES
		useLessDataForCalls:YES];
	TDAutoDownloadSettings *decoded = [TDAutoDownloadSettings objectWithJSON:[settings jsonRepresentation]];

	TGTestExpectTrue(&outcome, decoded != nil, "settings encoded to JSON must decode back into the typed object");
	TGTestExpectTrue(&outcome, decoded.isAutoDownloadEnabled, "the master switch must survive the round trip");
	TGTestExpectEqualLongLong(&outcome, decoded.maxPhotoFileSize, 1048576, "the photo cap must survive the round trip");
	TGTestExpectEqualLongLong(&outcome, decoded.maxVideoFileSize, 10485760, "the video cap must survive the round trip");
	TGTestExpectEqualLongLong(&outcome, decoded.maxOtherFileSize, 3145728, "the other cap must survive the round trip");
	TGTestExpectEqualLongLong(&outcome, decoded.videoUploadBitrate, 900, "the upload bitrate must survive the round trip");
	TGTestExpectTrue(&outcome,
			decoded.preloadLargeVideos && !decoded.preloadNextAudio && decoded.preloadStories && decoded.useLessDataForCalls,
			"the preload and calls flags must survive the round trip");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestTypedJSONWithWrongTypeIsRejected(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *wrongType = TDFixtureJSON(@"updateOption", @{});
	TGTestExpectTrue(&outcome, [TDAutoDownloadSettings objectWithJSON:wrongType] == nil,
			"JSON of another TDLib type must not be read as auto-download settings");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestLegacyMirrorNeedsEveryKey(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *legacy = [TGAutoDownloadTestLegacyEntry() mutableCopy];
	[legacy removeObjectForKey:@"useLessDataForCalls"];
	TGTestExpectTrue(&outcome, TGAutoDownloadSettingsFromLegacyMirror(legacy) == nil,
			"a legacy entry missing any field must not be converted, because the other fields would be invented");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestLegacyMirrorConvertsCompleteEntry(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutoDownloadSettings *settings = TGAutoDownloadSettingsFromLegacyMirror(TGAutoDownloadTestLegacyEntry());
	TGTestExpectTrue(&outcome, settings != nil, "a complete legacy entry must convert");
	TGTestExpectTrue(&outcome, settings.isAutoDownloadEnabled, "the legacy enabled flag must carry over");
	TGTestExpectEqualLongLong(&outcome, settings.maxPhotoFileSize, 1048576, "the legacy photo cap must carry over");
	TGTestExpectEqualLongLong(&outcome, settings.maxVideoFileSize, 10485760, "the legacy video cap must carry over");
	TGTestExpectEqualLongLong(&outcome, settings.maxOtherFileSize, 3145728, "the legacy other cap must carry over");
	TGTestExpectEqualLongLong(&outcome, settings.videoUploadBitrate, 900, "the legacy upload bitrate must carry over");
	TGTestExpectTrue(&outcome, settings.preloadLargeVideos && settings.preloadStories && !settings.preloadNextAudio,
			"the legacy preload flags must carry over");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestStoredPrefersTypedThenLegacy(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutoDownloadSettings *typed = TGAutoDownloadTestSettings(YES, 1048576, 10485760, 3145728);
	TGTestExpectTrue(&outcome, TGAutoDownloadSettingsFromStored([typed jsonRepresentation]) != nil,
			"settings saved as typed JSON must be read back");
	TGTestExpectTrue(&outcome, TGAutoDownloadSettingsFromStored(TGAutoDownloadTestLegacyEntry()) != nil,
			"a legacy entry saved before the typed model must still be read, so a restore does not lose it");
	TGTestExpectTrue(&outcome, TGAutoDownloadSettingsFromStored(nil) == nil,
			"nothing saved must stay nothing");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestNetworkNameRoundTripsEveryKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	for (NSNumber *value in @[ @(TDNetworkTypeKindNetworkTypeWiFi), @(TDNetworkTypeKindNetworkTypeMobile),
			@(TDNetworkTypeKindNetworkTypeMobileRoaming), @(TDNetworkTypeKindNetworkTypeOther),
			@(TDNetworkTypeKindNetworkTypeNone) ]) {
		TDNetworkTypeKind kind = (TDNetworkTypeKind)value.integerValue;
		TGTestExpectTrue(&outcome,
				[TGAutoDownloadNetworkName(TGAutoDownloadNetworkType(kind)) isEqualToString:TGAutoDownloadNetworkNameForKind(kind)],
				"every stored network name must round-trip through its typed network type");
	}

	return outcome;
}

TGTestOutcome TGAutoDownloadTestNetworkTypeNamedRejectsUnknownName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGAutoDownloadNetworkType(TDNetworkTypeKindUnknown) == nil,
			"a network name outside the stored set must not map to any network type");
	TGTestExpectTrue(&outcome, TGAutoDownloadNetworkName(nil) == nil,
			"a missing network type must have no stored name");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestPresetNamedPicksTheNamedPreset(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutoDownloadSettings *low = TGAutoDownloadTestSettings(YES, 102400, 524288, 524288);
	TDAutoDownloadSettings *medium = TGAutoDownloadTestSettings(YES, 524288, 1048576, 1048576);
	TDAutoDownloadSettings *high = TGAutoDownloadTestSettings(YES, 1048576, 10485760, 10485760);
	TDAutoDownloadSettingsPresets *presets = [TDAutoDownloadSettingsPresets objectWithJSON:TDFixtureJSON(@"autoDownloadSettingsPresets", @{
		@"low" : [low jsonRepresentation],
		@"medium" : [medium jsonRepresentation],
		@"high" : [high jsonRepresentation],
	})];

	TGTestExpectEqualLongLong(&outcome, TGAutoDownloadPresetSettings(presets, TGAutoDownloadPresetLow).maxPhotoFileSize, 102400,
			"the low name must pick the low preset");
	TGTestExpectEqualLongLong(&outcome, TGAutoDownloadPresetSettings(presets, TGAutoDownloadPresetHigh).maxVideoFileSize, 10485760,
			"the high name must pick the high preset");
	TGTestExpectTrue(&outcome, TGAutoDownloadPresetNamed(@"ultra") == TGAutoDownloadPresetNone,
			"a name that is not a preset must pick nothing");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestMissingPresetErrorCarriesCode(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDError *error = TGAutoDownloadMissingPresetError(TGAutoDownloadPresetLow);
	TGTestExpectEqualInteger(&outcome, error.code, 404, "a missing preset must travel as an error with its own code");
	TGTestExpectTrue(&outcome, [error.message containsString:@"low"],
			"the missing preset error must name the preset it could not find");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestDraftCopiesEveryField(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutoDownloadSettings *settings = [[TDAutoDownloadSettings alloc] initWithIsAutoDownloadEnabled:YES
		maxPhotoFileSize:1048576
		maxVideoFileSize:10485760
		maxOtherFileSize:3145728
		videoUploadBitrate:900
		preloadLargeVideos:YES
		preloadNextAudio:NO
		preloadStories:YES
		useLessDataForCalls:YES];
	TDAutoDownloadSettings *rebuilt = [[TGAutoDownloadDraft draftFromSettings:settings] settings];

	TGTestExpectTrue(&outcome, [[rebuilt jsonRepresentation] isEqualToDictionary:[settings jsonRepresentation]],
			"a draft must rebuild exactly the settings it was read from");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestLegacyMigrationKeepsTypedAndConvertsLegacy(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAutoDownloadSettings *typed = TGAutoDownloadTestSettings(NO, 1048576, 10485760, 3145728);
	NSDictionary *stored = @{ @"wifi" : [typed jsonRepresentation] };
	NSMutableDictionary *incomplete = [TGAutoDownloadTestLegacyEntry() mutableCopy];
	[incomplete removeObjectForKey:@"enabled"];
	NSDictionary *legacy = @{
		@"wifi" : TGAutoDownloadTestLegacyEntry(),
		@"mobile" : TGAutoDownloadTestLegacyEntry(),
		@"roaming" : incomplete,
	};
	NSDictionary *migrated = TGAutoDownloadMirrorAfterLegacyMigration(stored, legacy);

	TGTestExpectTrue(&outcome, [migrated[@"wifi"] isEqualToDictionary:stored[@"wifi"]],
			"a typed entry already stored must win over the legacy entry for the same network");
	TGTestExpectTrue(&outcome, [TDAutoDownloadSettings objectWithJSON:migrated[@"mobile"]] != nil,
			"a complete legacy entry for a network without typed settings must be converted");
	TGTestExpectTrue(&outcome, migrated[@"roaming"] == nil,
			"an incomplete legacy entry must be dropped rather than invented");
	TGTestExpectEqualInteger(&outcome, (NSInteger)migrated.count, 2,
			"the migrated mirror must hold exactly the typed and the converted entries");

	NSDictionary *fromNothing = TGAutoDownloadMirrorAfterLegacyMigration(nil, legacy);
	TGTestExpectTrue(&outcome, [TDAutoDownloadSettings objectWithJSON:fromNothing[@"mobile"]] != nil,
			"with nothing stored yet, the legacy entries must still convert");

	return outcome;
}

TGTestOutcome TGAutoDownloadTestDraftFromNilIsNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGAutoDownloadDraft draftFromSettings:nil] == nil,
			"a draft must not be invented for settings that were never stored");

	return outcome;
}
