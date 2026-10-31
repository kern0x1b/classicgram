#import "tg_chat_notification_draft_tests.h"
#import "TDFixtures.h"
#import "../../src/Utilities/TGChatNotificationDraft.h"
#import "TDChatNotificationSettings.h"

static NSDictionary *TGChatNotificationDraftTestWire(void) {
	return TDFixtureJSON(@"chatNotificationSettings", @{
		@"use_default_mute_for" : @NO,
		@"mute_for" : @1800,
		@"use_default_sound" : @NO,
		@"sound_id" : @9,
		@"use_default_show_preview" : @NO,
		@"show_preview" : @NO,
		@"use_default_mute_stories" : @NO,
		@"mute_stories" : @YES,
		@"use_default_story_sound" : @NO,
		@"story_sound_id" : @7,
		@"use_default_show_story_poster" : @NO,
		@"show_story_poster" : @YES,
		@"use_default_disable_pinned_message_notifications" : @NO,
		@"disable_pinned_message_notifications" : @YES,
		@"use_default_disable_mention_notifications" : @NO,
		@"disable_mention_notifications" : @YES,
	});
}

static TGChatNotificationDraft *TGChatNotificationDraftTestDecoded(NSDictionary *wire) {
	return [TGChatNotificationDraft draftFromSettings:[TDChatNotificationSettings objectWithJSON:wire]];
}

TGTestOutcome TGChatNotificationDraftTestDecodeReadsEveryFieldFromTDLibJSON(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatNotificationDraft *draft = TGChatNotificationDraftTestDecoded(TGChatNotificationDraftTestWire());

	TGTestExpectTrue(&outcome, draft != nil,
			"a well-formed chatNotificationSettings must decode into a draft");
	TGTestExpectTrue(&outcome, !draft.useDefaultMuteFor,
			"use_default_mute_for must decode");
	TGTestExpectEqualInteger(&outcome, draft.muteFor, 1800,
			"mute_for must decode");
	TGTestExpectTrue(&outcome, !draft.useDefaultSound,
			"use_default_sound must decode");
	TGTestExpectEqualLongLong(&outcome, draft.soundId, 9,
			"sound_id must decode");
	TGTestExpectTrue(&outcome, !draft.useDefaultShowPreview,
			"use_default_show_preview must decode");
	TGTestExpectTrue(&outcome, !draft.showPreview,
			"show_preview must decode");
	TGTestExpectTrue(&outcome, !draft.useDefaultMuteStories && draft.muteStories,
			"use_default_mute_stories and mute_stories must decode");
	TGTestExpectTrue(&outcome, !draft.useDefaultStorySound,
			"use_default_story_sound must decode");
	TGTestExpectEqualLongLong(&outcome, draft.storySoundId, 7,
			"story_sound_id must decode");
	TGTestExpectTrue(&outcome, !draft.useDefaultShowStoryPoster && draft.showStoryPoster,
			"use_default_show_story_poster and show_story_poster must decode");
	TGTestExpectTrue(&outcome,
			!draft.useDefaultDisablePinnedMessageNotifications && draft.disablePinnedMessageNotifications,
			"use_default_disable_pinned_message_notifications and disable_pinned_message_notifications must decode");
	TGTestExpectTrue(&outcome,
			!draft.useDefaultDisableMentionNotifications && draft.disableMentionNotifications,
			"use_default_disable_mention_notifications and disable_mention_notifications must decode");

	return outcome;
}

TGTestOutcome TGChatNotificationDraftTestDecodeReadsInt64IdsArrivingAsStrings(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *wire = [TGChatNotificationDraftTestWire() mutableCopy];
	wire[@"sound_id"] = @"4916474540642132837";
	wire[@"story_sound_id"] = @"4916474540642132838";

	TGChatNotificationDraft *draft = TGChatNotificationDraftTestDecoded(wire);

	TGTestExpectEqualLongLong(&outcome, draft.soundId, 4916474540642132837LL,
			"a chat's custom sound id arrives as a string and must not be dropped");
	TGTestExpectEqualLongLong(&outcome, draft.storySoundId, 4916474540642132838LL,
			"a chat's custom story sound id is int64 too and must survive");

	return outcome;
}

TGTestOutcome TGChatNotificationDraftTestDecodeOfAnotherTypeIsRejected(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *wire = [TGChatNotificationDraftTestWire() mutableCopy];
	wire[@"@type"] = @"chat";

	TGTestExpectTrue(&outcome, TGChatNotificationDraftTestDecoded(wire) == nil,
			"a JSON object of another @type must not decode into a draft");

	return outcome;
}

TGTestOutcome TGChatNotificationDraftTestDraftFromNilIsNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGChatNotificationDraft draftFromSettings:nil] == nil,
			"a chat with no notification settings must yield no draft, not an empty one");

	return outcome;
}

TGTestOutcome TGChatNotificationDraftTestMutedFollowsMuteFor(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatNotificationDraft *draft = [TGChatNotificationDraft draftFromSettings:[TGChatNotificationDraft resetSettings]];

	TGTestExpectTrue(&outcome, !draft.muted,
			"a zero mute_for must read as not muted");
	draft.muteFor = 1;
	TGTestExpectTrue(&outcome, draft.muted,
			"any positive mute_for must read as muted");
	draft.muteFor = INT32_MAX;
	TGTestExpectTrue(&outcome, draft.muted,
			"a forever mute must read as muted");

	return outcome;
}

TGTestOutcome TGChatNotificationDraftTestUsesDefaultMuteAndPreviewNeedsBothFlags(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatNotificationDraft *draft = [TGChatNotificationDraft draftFromSettings:[TGChatNotificationDraft resetSettings]];

	TGTestExpectTrue(&outcome, draft.usesDefaultMuteAndPreview,
			"reset settings use the default for both mute and preview");
	draft.useDefaultMuteFor = NO;
	TGTestExpectTrue(&outcome, !draft.usesDefaultMuteAndPreview,
			"a custom mute alone must not count as using the defaults");
	draft.useDefaultMuteFor = YES;
	draft.useDefaultShowPreview = NO;
	TGTestExpectTrue(&outcome, !draft.usesDefaultMuteAndPreview,
			"a custom preview alone must not count as using the defaults");

	return outcome;
}

TGTestOutcome TGChatNotificationDraftTestSettingsRoundTripsEveryField(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatNotificationDraft *first = TGChatNotificationDraftTestDecoded(TGChatNotificationDraftTestWire());
	TGChatNotificationDraft *second = [TGChatNotificationDraft draftFromSettings:[first settings]];

	TGTestExpectTrue(&outcome,
			[[[first settings] jsonRepresentation] isEqualToDictionary:[[second settings] jsonRepresentation]],
			"every field must survive draft, settings and draft again unchanged");

	return outcome;
}

TGTestOutcome TGChatNotificationDraftTestResetSettingsHandsEveryFieldBackToDefault(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatNotificationDraft *draft = [TGChatNotificationDraft draftFromSettings:[TGChatNotificationDraft resetSettings]];

	TGTestExpectTrue(&outcome,
			draft.useDefaultMuteFor && draft.useDefaultSound && draft.useDefaultShowPreview &&
			draft.useDefaultMuteStories && draft.useDefaultStorySound && draft.useDefaultShowStoryPoster &&
			draft.useDefaultDisablePinnedMessageNotifications && draft.useDefaultDisableMentionNotifications,
			"reset must hand every use-default flag back to the default");
	TGTestExpectEqualInteger(&outcome, draft.muteFor, 0,
			"reset must clear mute_for");
	TGTestExpectEqualLongLong(&outcome, draft.soundId, 0,
			"reset must clear sound_id");
	TGTestExpectTrue(&outcome, draft.showPreview,
			"reset must show previews, the default");
	TGTestExpectEqualLongLong(&outcome, draft.storySoundId, 0,
			"reset must clear story_sound_id");
	TGTestExpectTrue(&outcome,
			!draft.muteStories && !draft.showStoryPoster &&
			!draft.disablePinnedMessageNotifications && !draft.disableMentionNotifications,
			"reset must clear the explicit story and notification flags");

	return outcome;
}

TGTestOutcome TGChatNotificationDraftTestEditingMuteForClearsUseDefaultMute(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatNotificationDraft *draft = [TGChatNotificationDraft draftFromSettings:[TGChatNotificationDraft resetSettings]];
	draft.muteFor = INT32_MAX;
	draft.useDefaultMuteFor = NO;

	TDChatNotificationSettings *written = [draft settings];
	TGTestExpectTrue(&outcome, draft.muted && !draft.usesDefaultMuteAndPreview,
			"a forever mute with the default flag cleared must read as muted and not as the default");
	TGTestExpectTrue(&outcome, !written.useDefaultMuteFor,
			"the written settings must carry the cleared default flag");
	TGTestExpectEqualInteger(&outcome, written.muteFor, INT32_MAX,
			"the written settings must carry the forever mute");

	return outcome;
}

TGTestOutcome TGChatNotificationDraftTestEditingPreviewClearsUseDefaultPreview(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatNotificationDraft *draft = [TGChatNotificationDraft draftFromSettings:[TGChatNotificationDraft resetSettings]];
	draft.showPreview = NO;
	draft.useDefaultShowPreview = NO;

	TDChatNotificationSettings *written = [draft settings];
	TGTestExpectTrue(&outcome, !written.showPreview && !written.useDefaultShowPreview,
			"a hidden preview with the default flag cleared must be written as an explicit choice");
	TGTestExpectTrue(&outcome, !draft.usesDefaultMuteAndPreview,
			"a custom preview must not count as using the defaults");

	return outcome;
}
