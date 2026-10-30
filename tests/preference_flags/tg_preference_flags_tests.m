#import "tg_preference_flags_tests.h"
#import "../../src/Utilities/TGPreferenceFlags.h"
#import "../../src/Utilities/TGPreferenceFaultNotice.h"
#import "../../src/Services/TGStickerSuggestMode.h"
#import "../../src/Storage/TGNotificationTone.h"
#import "../../src/Theme/TGMessageFontSize.h"
#import "TGAccountManager.h"
#import "TGPreferences.h"
#import "TGStrings.h"

static void TGPreferenceFlagsForget(NSString *key) {
	[[NSUserDefaults standardUserDefaults] removeObjectForKey:key];
}

static NSString *TGPreferenceFlagsNoticeText = nil;
static NSInteger TGPreferenceFlagsNoticeCount = 0;

static void TGPreferenceFlagsCaptureNotices(void) {
	TGPreferenceFlagsNoticeText = nil;
	TGPreferenceFlagsNoticeCount = 0;
	[TGPreferenceFaultNotice setPresenter:^BOOL(NSString *text) {
		TGPreferenceFlagsNoticeText = text;
		TGPreferenceFlagsNoticeCount++;
		return YES;
	}];
}

static BOOL TGPreferenceFlagsSetterRaises(void (^setter)(void)) {
	BOOL raised = NO;
	@try {
		setter();
	}
	@catch (NSException *exception) {
		raised = [exception.name isEqualToString:NSInternalInconsistencyException];
	}
	return raised;
}

TGTestOutcome TGPreferenceFlagsTestStickerFlagsDefaultOn(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGPreferenceFlagsForget(@"TGStickerLoopAnimated");
	TGTestExpectTrue(&outcome, [TGPreferences stickersLoopAnimatedEnabled],
			"animated stickers loop on a fresh install, as they do on every other Telegram");

	[[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"TGStickerLoopAnimated"];
	TGTestExpectTrue(&outcome, ![TGPreferences stickersLoopAnimatedEnabled],
			"turning the switch off is remembered");

	[[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"TGStickerLoopAnimated"];
	TGTestExpectTrue(&outcome, [TGPreferences stickersLoopAnimatedEnabled],
			"and turning it back on is remembered too");
	TGPreferenceFlagsForget(@"TGStickerLoopAnimated");

	TGPreferenceFlagsForget(@"TGStickerLargeEmoji");
	TGTestExpectTrue(&outcome, [TGPreferences stickersLargeEmojiEnabled],
			"large emoji is on by default, the flag this one was modelled on");

	return outcome;
}

TGTestOutcome TGPreferenceFlagsTestChatListLayoutUnsetReadsDeclaredDefault(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGPreferenceFlagsForget(@"TGChatListLayout");
	NSError *error = nil;
	NSString *layout = [TGPreferences chatListLayoutWithError:&error];
	TGTestExpectTrue(&outcome, error == nil,
			"a layout that was never set reads without an error");
	TGTestExpectTrue(&outcome, [layout isEqualToString:@"b"],
			"and reads the declared never-set default");

	[[NSUserDefaults standardUserDefaults] setObject:@"a" forKey:@"TGChatListLayout"];
	error = nil;
	layout = [TGPreferences chatListLayoutWithError:&error];
	TGTestExpectTrue(&outcome, error == nil && [layout isEqualToString:@"a"],
			"a valid stored layout is read as it is");
	TGPreferenceFlagsForget(@"TGChatListLayout");

	return outcome;
}

TGTestOutcome TGPreferenceFlagsTestInvalidChatListLayoutIsAnErrorNotACoercion(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGPreferenceFlagsCaptureNotices();

	[[NSUserDefaults standardUserDefaults] setObject:@"zz" forKey:@"TGChatListLayout"];
	NSError *error = nil;
	NSString *layout = [TGPreferences chatListLayoutWithError:&error];
	TGTestExpectTrue(&outcome, layout == nil,
			"an invalid stored layout returns nothing rather than the default");
	TGTestExpectTrue(&outcome, [error.domain isEqualToString:TGPreferencesErrorDomain],
			"the failure is in the preferences error domain");
	TGTestExpectEqualInteger(&outcome, error.code, TGPreferencesErrorInvalidStoredValue,
			"with the invalid-stored-value code");
	TGTestExpectTrue(&outcome, [[error.userInfo objectForKey:@"key"] isEqualToString:@"TGChatListLayout"],
			"naming the defaults key");
	TGTestExpectTrue(&outcome, [[error.userInfo objectForKey:@"value"] isEqualToString:@"zz"],
			"and carrying the stored value");
	TGTestExpectTrue(&outcome, [[[NSUserDefaults standardUserDefaults] objectForKey:@"TGChatListLayout"] isEqualToString:@"zz"],
			"a read leaves the invalid value in place until it is reset");
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 0,
			"a read alone shows no notice");

	TGPreferenceFlagsForget(@"TGChatListLayout");
	return outcome;
}

TGTestOutcome TGPreferenceFlagsTestResetRemovesInvalidValueOnce(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGPreferenceFlagsCaptureNotices();

	[[NSUserDefaults standardUserDefaults] setObject:@"zz" forKey:@"TGChatListLayout"];
	NSError *error = nil;
	[TGPreferences chatListLayoutWithError:&error];
	TGTestExpectTrue(&outcome, [TGPreferences resetChatListLayoutAfterFault:error],
			"resetting an invalid value reports that it removed one");
	TGTestExpectTrue(&outcome, [[NSUserDefaults standardUserDefaults] objectForKey:@"TGChatListLayout"] == nil,
			"and the stored value is gone");
	NSDictionary *record = [[TGPreferences faultRecords] lastObject];
	TGTestExpectTrue(&outcome, [[record objectForKey:@"key"] isEqualToString:@"TGChatListLayout"],
			"the reset is recorded under its defaults key");
	TGTestExpectTrue(&outcome, [[record objectForKey:@"value"] isEqualToString:@"zz"],
			"with the value it removed");
	TGTestExpectTrue(&outcome, [record objectForKey:@"date"] != nil,
			"and the time it happened");
	TGTestExpectTrue(&outcome, ![TGPreferences resetChatListLayoutAfterFault:error],
			"a second reset of the same fault does nothing");

	error = nil;
	NSString *layout = [TGPreferences chatListLayoutWithError:&error];
	TGTestExpectTrue(&outcome, error == nil && [layout isEqualToString:@"b"],
			"after the reset the read is the declared default with no error");
	return outcome;
}

TGTestOutcome TGPreferenceFlagsTestResetOnlyTouchesItsOwnInvalidValue(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGPreferenceFlagsCaptureNotices();
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

	[defaults setObject:@"zz" forKey:@"TGChatListLayout"];
	NSError *error = nil;
	[TGPreferences chatListLayoutWithError:&error];
	TGTestExpectTrue(&outcome, ![TGPreferences resetVoicePlaybackRateAfterFault:error],
			"a fault for one key cannot reset another");
	TGTestExpectTrue(&outcome, [[defaults objectForKey:@"TGChatListLayout"] isEqualToString:@"zz"],
			"and leaves the value where it was");

	[defaults setObject:@"a" forKey:@"TGChatListLayout"];
	TGTestExpectTrue(&outcome, ![TGPreferences resetChatListLayoutAfterFault:error],
			"a value that became valid after the fault is not reset");
	TGTestExpectTrue(&outcome, [[defaults objectForKey:@"TGChatListLayout"] isEqualToString:@"a"],
			"and the valid value is kept");

	TGTestExpectTrue(&outcome, ![TGPreferences resetChatListLayoutAfterFault:nil],
			"a missing fault resets nothing");
	TGPreferenceFlagsForget(@"TGChatListLayout");
	return outcome;
}

TGTestOutcome TGPreferenceFlagsTestChatListLayoutFaultResetsAndNotifiesOnce(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGPreferenceFlagsCaptureNotices();

	[[NSUserDefaults standardUserDefaults] setObject:@"zz" forKey:@"TGChatListLayout"];
	NSString *layout = [TGPreferenceFlags chatListLayout];
	TGTestExpectTrue(&outcome, [layout isEqualToString:@"b"],
			"the flag reads the declared default once the invalid value is reset");
	TGTestExpectTrue(&outcome, [[NSUserDefaults standardUserDefaults] objectForKey:@"TGChatListLayout"] == nil,
			"the invalid value is removed");
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 1,
			"the user is told once");
	TGTestExpectTrue(&outcome, [TGPreferenceFlagsNoticeText isEqualToString:TGStr_Toast_SettingReset(TGStr_Settings_ChatList())],
			"with the title of the setting");

	[TGPreferenceFlags chatListLayout];
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 1,
			"and not again on the next read");
	TGPreferenceFlagsForget(@"TGChatListLayout");
	return outcome;
}

TGTestOutcome TGPreferenceFlagsTestVoicePlaybackRateCases(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGPreferenceFlagsCaptureNotices();
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

	TGPreferenceFlagsForget(@"TGVoicePlaybackRate");
	TGTestExpectEqualDouble(&outcome, [TGPreferenceFlags voicePlaybackRate], 1.0, 0.0001,
			"a rate that was never set is the declared default");

	[defaults setFloat:1.5f forKey:@"TGVoicePlaybackRate"];
	TGTestExpectEqualDouble(&outcome, [TGPreferenceFlags voicePlaybackRate], 1.5, 0.0001,
			"a rate written by the old float setter is read as it is");
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 0,
			"a valid rate shows no notice");

	[defaults setDouble:0.0 forKey:@"TGVoicePlaybackRate"];
	TGTestExpectEqualDouble(&outcome, [TGPreferenceFlags voicePlaybackRate], 1.0, 0.0001,
			"a zero rate is reset and the read gives the declared default");
	TGTestExpectTrue(&outcome, [defaults objectForKey:@"TGVoicePlaybackRate"] == nil,
			"the zero rate is removed");
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 1,
			"a zero rate is reported once");
	TGTestExpectTrue(&outcome, [TGPreferenceFlagsNoticeText isEqualToString:TGStr_Toast_SettingReset(TGStr_Music_PlaybackSpeed())],
			"under the playback speed title");

	[TGPreferenceFlags setVoicePlaybackRate:2.0f];
	TGTestExpectEqualDouble(&outcome, [TGPreferenceFlags voicePlaybackRate], 2.0, 0.0001,
			"a rate in the list is stored and read back");
	TGPreferenceFlagsForget(@"TGVoicePlaybackRate");
	return outcome;
}

TGTestOutcome TGPreferenceFlagsTestSettersRejectValuesOutsideTheirLists(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

	TGPreferenceFlagsForget(@"TGChatListLayout");
	TGTestExpectTrue(&outcome, TGPreferenceFlagsSetterRaises(^{ [TGPreferences setChatListLayout:@"zz"]; }),
			"a chat list layout outside its list raises instead of being stored");
	TGTestExpectTrue(&outcome, [defaults objectForKey:@"TGChatListLayout"] == nil,
			"and nothing is written");

	TGPreferenceFlagsForget(@"TGVoicePlaybackRate");
	TGTestExpectTrue(&outcome, TGPreferenceFlagsSetterRaises(^{ [TGPreferenceFlags setVoicePlaybackRate:1.25f]; }),
			"a playback rate outside its list raises instead of being stored");
	TGTestExpectTrue(&outcome, [defaults objectForKey:@"TGVoicePlaybackRate"] == nil,
			"and nothing is written for it either");
	return outcome;
}

TGTestOutcome TGPreferenceFlagsTestResetNoticeMessageText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGStr_Toast_SettingReset(@"Chat List") isEqualToString:@"Setting Chat List was invalid and has been reset"],
			"the notice names the setting and says it was reset");
	return outcome;
}

TGTestOutcome TGPreferenceFlagsTestStickersSuggestModeCases(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGPreferenceFlagsCaptureNotices();
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

	TGPreferenceFlagsForget(@"TGStickerSuggestMode");
	TGTestExpectEqualInteger(&outcome, TGStickersSuggestMode(), TGStickerSuggestModeAll,
			"a suggest mode that was never set is all sets");
	TGTestExpectTrue(&outcome, [defaults objectForKey:@"TGStickerSuggestMode"] == nil,
			"and reading it writes nothing");
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 0,
			"and shows no notice");

	[TGPreferences setStickersSuggestMode:TGStickerSuggestModeInstalled];
	TGTestExpectEqualInteger(&outcome, TGStickersSuggestMode(), TGStickerSuggestModeInstalled,
			"a mode in the list is read back");

	[defaults setInteger:7 forKey:@"TGStickerSuggestMode"];
	TGTestExpectEqualInteger(&outcome, TGStickersSuggestMode(), TGStickerSuggestModeAll,
			"an out-of-range stored mode reads as the declared default once it is reset");
	TGTestExpectTrue(&outcome, [defaults objectForKey:@"TGStickerSuggestMode"] == nil,
			"and the stored value is removed");
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 1,
			"the user is told once");
	TGTestExpectTrue(&outcome, [TGPreferenceFlagsNoticeText isEqualToString:TGStr_Toast_SettingReset(TGStr_Stickers_SuggestStickers())],
			"with the title of the setting");
	TGStickersSuggestMode();
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 1,
			"and not again on the next read");

	TGTestExpectTrue(&outcome, TGPreferenceFlagsSetterRaises(^{ [TGPreferences setStickersSuggestMode:3]; }),
			"a suggest mode outside its list raises instead of being stored");
	TGTestExpectTrue(&outcome, [defaults objectForKey:@"TGStickerSuggestMode"] == nil,
			"and nothing is written for it");
	TGPreferenceFlagsForget(@"TGStickerSuggestMode");
	return outcome;
}

TGTestOutcome TGPreferenceFlagsTestNotificationToneCases(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGPreferenceFlagsCaptureNotices();
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	NSString *key = [TGAccountManager defaultsKey:@"TGNotificationToneId"];

	[defaults removeObjectForKey:key];
	TGTestExpectEqualLongLong(&outcome, [TGNotificationTone selectedToneId], TGNotificationToneSystem,
			"a tone that was never chosen is the system tone");
	TGTestExpectTrue(&outcome, [defaults objectForKey:key] == nil,
			"and reading it writes nothing");
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 0,
			"and shows no notice");

	[TGNotificationTone setSelectedToneId:5];
	TGTestExpectEqualLongLong(&outcome, [TGNotificationTone selectedToneId], 5,
			"a built-in tone is read back");
	TGTestExpectTrue(&outcome, [[TGNotificationTone nameForToneId:5] isEqualToString:TGStr_NotificationsSound_Bell()],
			"and named from the built-in list");

	[TGNotificationTone setSelectedToneId:TGNotificationToneSystem];
	TGTestExpectEqualLongLong(&outcome, [TGNotificationTone selectedToneId], TGNotificationToneSystem,
			"the system tone is stored and read back");
	TGTestExpectTrue(&outcome, [[TGNotificationTone nameForToneId:TGNotificationToneSystem] isEqualToString:TGStr_UserInfo_NotificationsDefault()],
			"and named as the default");

	[defaults setObject:@42 forKey:key];
	TGTestExpectEqualLongLong(&outcome, [TGNotificationTone selectedToneId], TGNotificationToneSystem,
			"a tone that is not in the list reads as the system tone once it is reset");
	TGTestExpectTrue(&outcome, [defaults objectForKey:key] == nil,
			"and the stored value is removed");
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 1,
			"the user is told once");
	TGTestExpectTrue(&outcome, [TGPreferenceFlagsNoticeText isEqualToString:TGStr_Toast_SettingReset(TGStr_Notifications_TextTone())],
			"with the title of the setting");
	[TGNotificationTone selectedToneId];
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 1,
			"and not again on the next read");

	TGTestExpectTrue(&outcome, TGPreferenceFlagsSetterRaises(^{ [TGNotificationTone setSelectedToneId:42]; }),
			"a tone outside the list raises instead of being stored");
	TGTestExpectTrue(&outcome, [defaults objectForKey:key] == nil,
			"and nothing is written for it");
	[defaults removeObjectForKey:key];
	return outcome;
}

TGTestOutcome TGPreferenceFlagsTestNoticeWaitsForAWindowThenPresentsOnce(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	__block NSMutableArray *shown = [[NSMutableArray alloc] init];
	__block BOOL hasWindow = NO;

	[TGPreferenceFaultNotice setPresenter:^BOOL(NSString *text) {
		if (!hasWindow)
			return NO;
		[shown addObject:text];
		return YES;
	}];
	[TGPreferenceFaultNotice reportResetOfSetting:@"Alpha"];
	TGTestExpectEqualInteger(&outcome, [shown count], 0,
			"without a window the notice is not shown");

	[TGPreferenceFaultNotice presentPending];
	TGTestExpectEqualInteger(&outcome, [shown count], 0,
			"and presenting again with no window still shows nothing");

	hasWindow = YES;
	[TGPreferenceFaultNotice presentPending];
	TGTestExpectEqualInteger(&outcome, [shown count], 1,
			"the pending notice is shown once a window exists");
	TGTestExpectTrue(&outcome, [[shown firstObject] isEqualToString:TGStr_Toast_SettingReset(@"Alpha")],
			"with its text");

	[TGPreferenceFaultNotice presentPending];
	TGTestExpectEqualInteger(&outcome, [shown count], 1,
			"and is not shown a second time");

	hasWindow = NO;
	[TGPreferenceFaultNotice reportResetOfSetting:@"Beta"];
	TGTestExpectEqualInteger(&outcome, [shown count], 1,
			"a notice reported without a window waits");

	hasWindow = YES;
	[TGPreferenceFaultNotice setPresenter:^BOOL(NSString *text) {
		[shown addObject:text];
		return YES;
	}];
	TGTestExpectEqualInteger(&outcome, [shown count], 2,
			"installing a presenter shows what is waiting");
	TGTestExpectTrue(&outcome, [[shown lastObject] isEqualToString:TGStr_Toast_SettingReset(@"Beta")],
			"and it is the notice that waited");

	[TGPreferenceFaultNotice presentPending];
	TGTestExpectEqualInteger(&outcome, [shown count], 2,
			"nothing is left to show after it");
	[TGPreferenceFaultNotice setPresenter:nil];
	return outcome;
}

TGTestOutcome TGPreferenceFlagsTestMessageFontSizeCases(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGPreferenceFlagsCaptureNotices();
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];

	NSArray *expectedSizes = @[ @14.0f, @15.0f, @16.0f, @17.0f, @19.0f, @23.0f, @26.0f ];
	TGTestExpectTrue(&outcome, [[TGMessageFontSize sizes] isEqualToArray:expectedSizes],
			"the sizes are the declared list");
	TGTestExpectEqualDouble(&outcome, [TGMessageFontSize defaultSize], 16.0, 0.0001,
			"the default size is 16");

	TGPreferenceFlagsForget(@"messageFontSize");
	TGTestExpectEqualDouble(&outcome, [TGMessageFontSize storedSize], 16.0, 0.0001,
			"a size that was never set is the declared default");
	TGTestExpectTrue(&outcome, [defaults objectForKey:@"messageFontSize"] == nil,
			"and the read writes nothing");
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 0,
			"and shows no notice");

	[TGMessageFontSize setSize:23.0f];
	TGTestExpectEqualDouble(&outcome, [TGMessageFontSize storedSize], 23.0, 0.0001,
			"a size in the list is stored and read back");

	[defaults setFloat:17.0f forKey:@"messageFontSize"];
	TGTestExpectEqualDouble(&outcome, [TGMessageFontSize storedSize], 17.0, 0.0001,
			"a size written by the old float setter is read as it is");
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 0,
			"a valid size shows no notice");

	[defaults setFloat:18.0f forKey:@"messageFontSize"];
	TGTestExpectEqualDouble(&outcome, [TGMessageFontSize storedSize], 16.0, 0.0001,
			"a size outside the list is reset and the default is read");
	TGTestExpectTrue(&outcome, [defaults objectForKey:@"messageFontSize"] == nil,
			"and the invalid size is removed");
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 1,
			"the user is told once");
	TGTestExpectTrue(&outcome, [TGPreferenceFlagsNoticeText isEqualToString:TGStr_Toast_SettingReset(TGStr_ChatSettings_TextSize())],
			"with the title of the setting");

	[defaults setFloat:0.0f forKey:@"messageFontSize"];
	TGTestExpectEqualDouble(&outcome, [TGMessageFontSize storedSize], 16.0, 0.0001,
			"a zero size is reset too, not read as a size");
	TGTestExpectEqualInteger(&outcome, TGPreferenceFlagsNoticeCount, 2,
			"and reported once more");

	TGPreferenceFlagsForget(@"messageFontSize");
	TGTestExpectTrue(&outcome, TGPreferenceFlagsSetterRaises(^{ [TGMessageFontSize setSize:18.0f]; }),
			"a size outside the list raises instead of being stored");
	TGTestExpectTrue(&outcome, [defaults objectForKey:@"messageFontSize"] == nil,
			"and nothing is written");
	return outcome;
}
