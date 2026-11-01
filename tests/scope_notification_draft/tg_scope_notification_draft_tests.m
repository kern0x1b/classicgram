#import "tg_scope_notification_draft_tests.h"
#import "TDFixtures.h"
#import "../../src/Utilities/TGScopeNotificationDraft.h"
#import "TDScopeNotificationSettings.h"

static NSDictionary *TGScopeNotificationDraftTestWire(void) {
	return TDFixtureJSON(@"scopeNotificationSettings", @{
		@"mute_for" : @1800,
		@"sound_id" : @9,
		@"show_preview" : @NO,
		@"use_default_mute_stories" : @NO,
		@"mute_stories" : @YES,
		@"story_sound_id" : @7,
		@"show_story_poster" : @YES,
		@"disable_pinned_message_notifications" : @YES,
		@"disable_mention_notifications" : @YES,
	});
}

static TGScopeNotificationDraft *TGScopeNotificationDraftTestDecoded(NSDictionary *wire) {
	return [TGScopeNotificationDraft draftFromSettings:[TDScopeNotificationSettings objectWithJSON:wire]];
}

TGTestOutcome TGScopeNotificationDraftTestDecodeReadsEveryFieldFromTDLibJSON(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScopeNotificationDraft *draft = TGScopeNotificationDraftTestDecoded(TGScopeNotificationDraftTestWire());

	TGTestExpectTrue(&outcome, draft != nil,
			"a well-formed scopeNotificationSettings must decode into a draft");
	TGTestExpectEqualInteger(&outcome, draft.muteFor, 1800,
			"mute_for must decode");
	TGTestExpectEqualLongLong(&outcome, draft.soundId, 9,
			"sound_id must decode");
	TGTestExpectTrue(&outcome, !draft.showPreview,
			"show_preview must decode");
	TGTestExpectTrue(&outcome, !draft.useDefaultMuteStories && draft.muteStories,
			"use_default_mute_stories and mute_stories must decode");
	TGTestExpectEqualLongLong(&outcome, draft.storySoundId, 7,
			"story_sound_id must decode");
	TGTestExpectTrue(&outcome, draft.showStoryPoster,
			"show_story_poster must decode");
	TGTestExpectTrue(&outcome,
			draft.disablePinnedMessageNotifications && draft.disableMentionNotifications,
			"disable_pinned_message_notifications and disable_mention_notifications must decode");

	return outcome;
}

TGTestOutcome TGScopeNotificationDraftTestDecodeReadsInt64IdsArrivingAsStrings(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *wire = [TGScopeNotificationDraftTestWire() mutableCopy];
	wire[@"sound_id"] = @"4916474540642132837";
	wire[@"story_sound_id"] = @"4916474540642132838";

	TGScopeNotificationDraft *draft = TGScopeNotificationDraftTestDecoded(wire);

	TGTestExpectEqualLongLong(&outcome, draft.soundId, 4916474540642132837LL,
			"a scope's sound id arrives as a string and must not be dropped");
	TGTestExpectEqualLongLong(&outcome, draft.storySoundId, 4916474540642132838LL,
			"a scope's story sound id is int64 too and must survive");

	return outcome;
}

TGTestOutcome TGScopeNotificationDraftTestDecodeOfAnotherTypeIsRejected(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *wire = [TGScopeNotificationDraftTestWire() mutableCopy];
	wire[@"@type"] = @"chatNotificationSettings";

	TGTestExpectTrue(&outcome, TGScopeNotificationDraftTestDecoded(wire) == nil,
			"a JSON object of another @type must not decode into a draft");

	return outcome;
}

TGTestOutcome TGScopeNotificationDraftTestDraftFromNilIsNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGScopeNotificationDraft draftFromSettings:nil] == nil,
			"a scope with no notification settings must yield no draft, not an empty one");

	return outcome;
}

TGTestOutcome TGScopeNotificationDraftTestMutedFollowsMuteFor(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScopeNotificationDraft *draft = TGScopeNotificationDraftTestDecoded(TGScopeNotificationDraftTestWire());

	draft.muteFor = 0;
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

TGTestOutcome TGScopeNotificationDraftTestSettingsRoundTripsEveryField(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScopeNotificationDraft *first = TGScopeNotificationDraftTestDecoded(TGScopeNotificationDraftTestWire());
	TGScopeNotificationDraft *second = [TGScopeNotificationDraft draftFromSettings:[first settings]];

	TGTestExpectTrue(&outcome,
			[[[first settings] jsonRepresentation] isEqualToDictionary:[[second settings] jsonRepresentation]],
			"every field must survive draft, settings and draft again unchanged");

	return outcome;
}

TGTestOutcome TGScopeNotificationDraftTestEditingOneFieldLeavesTheRestUntouched(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScopeNotificationDraft *draft = TGScopeNotificationDraftTestDecoded(TGScopeNotificationDraftTestWire());
	draft.showPreview = YES;

	TDScopeNotificationSettings *written = [draft settings];
	TGTestExpectTrue(&outcome, written.showPreview,
			"the edited preview must be written");
	TGTestExpectEqualInteger(&outcome, written.muteFor, 1800,
			"an edit of the preview must not touch mute_for");
	TGTestExpectEqualLongLong(&outcome, written.soundId, 9,
			"an edit of the preview must not touch sound_id");
	TGTestExpectTrue(&outcome,
			written.disablePinnedMessageNotifications && written.disableMentionNotifications,
			"an edit of the preview must not touch the notification flags");

	return outcome;
}

TGTestOutcome TGScopeNotificationDraftTestEditingMuteForToForeverIsWritten(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScopeNotificationDraft *draft = TGScopeNotificationDraftTestDecoded(TGScopeNotificationDraftTestWire());
	draft.muteFor = INT32_MAX;

	TDScopeNotificationSettings *written = [draft settings];
	TGTestExpectTrue(&outcome, draft.muted,
			"a forever mute must read as muted after the edit");
	TGTestExpectEqualInteger(&outcome, written.muteFor, INT32_MAX,
			"the written settings must carry the forever mute");

	return outcome;
}
