#import "tg_reaction_notification_draft_tests.h"
#import "TDFixtures.h"
#import "../../src/Utilities/TGReactionNotificationDraft.h"
#import "TDReactionNotificationSettings.h"

static NSDictionary *TGReactionNotificationDraftTestWire(void) {
	return TDFixtureJSON(@"reactionNotificationSettings", @{
		@"message_reaction_source" : TDFixtureJSON(@"reactionNotificationSourceAll", @{}),
		@"story_reaction_source" : TDFixtureJSON(@"reactionNotificationSourceContacts", @{}),
		@"poll_vote_source" : TDFixtureJSON(@"reactionNotificationSourceNone", @{}),
		@"sound_id" : @77,
		@"show_preview" : @NO,
	});
}

static TGReactionNotificationDraft *TGReactionNotificationDraftTestDecoded(NSDictionary *wire) {
	return [TGReactionNotificationDraft draftFromSettings:[TDReactionNotificationSettings objectWithJSON:wire]];
}

TGTestOutcome TGReactionNotificationDraftTestDecodeReadsEveryFieldFromTDLibJSON(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGReactionNotificationDraft *draft = TGReactionNotificationDraftTestDecoded(TGReactionNotificationDraftTestWire());

	TGTestExpectTrue(&outcome, draft != nil,
			"a well-formed reactionNotificationSettings must decode into a draft");
	TGTestExpectEqualInteger(&outcome, draft.messageSource,
			TDReactionNotificationSourceKindReactionNotificationSourceAll,
			"message_reaction_source must decode");
	TGTestExpectEqualInteger(&outcome, draft.storySource,
			TDReactionNotificationSourceKindReactionNotificationSourceContacts,
			"story_reaction_source must decode");
	TGTestExpectEqualInteger(&outcome, draft.pollVoteSource,
			TDReactionNotificationSourceKindReactionNotificationSourceNone,
			"poll_vote_source must decode");
	TGTestExpectEqualLongLong(&outcome, draft.soundId, 77,
			"sound_id must decode");
	TGTestExpectTrue(&outcome, !draft.showPreview,
			"show_preview must decode");

	return outcome;
}

TGTestOutcome TGReactionNotificationDraftTestDecodeReadsInt64IdsArrivingAsStrings(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *wire = [TGReactionNotificationDraftTestWire() mutableCopy];
	wire[@"sound_id"] = @"4916474540642132837";

	TGReactionNotificationDraft *draft = TGReactionNotificationDraftTestDecoded(wire);

	TGTestExpectEqualLongLong(&outcome, draft.soundId, 4916474540642132837LL,
			"a reaction sound id arrives as a string and must not be dropped");

	return outcome;
}

TGTestOutcome TGReactionNotificationDraftTestDecodeOfAnotherTypeIsRejected(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *wire = [TGReactionNotificationDraftTestWire() mutableCopy];
	wire[@"@type"] = @"scopeNotificationSettings";

	TGTestExpectTrue(&outcome, TGReactionNotificationDraftTestDecoded(wire) == nil,
			"a JSON object of another @type must not decode into a draft");

	return outcome;
}

TGTestOutcome TGReactionNotificationDraftTestDraftFromNilIsNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGReactionNotificationDraft draftFromSettings:nil] == nil,
			"missing reaction settings must yield no draft, not an empty one");

	return outcome;
}

TGTestOutcome TGReactionNotificationDraftTestSourceNamesRoundTrip(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[[TGReactionNotificationDraft nameForSourceKind:TDReactionNotificationSourceKindReactionNotificationSourceAll] isEqualToString:@"all"] &&
			[[TGReactionNotificationDraft nameForSourceKind:TDReactionNotificationSourceKindReactionNotificationSourceContacts] isEqualToString:@"contacts"] &&
			[[TGReactionNotificationDraft nameForSourceKind:TDReactionNotificationSourceKindReactionNotificationSourceNone] isEqualToString:@"none"],
			"each source kind must be stored under the name the screens use");
	TGTestExpectTrue(&outcome,
			[TGReactionNotificationDraft sourceKindForName:@"contacts"] == TDReactionNotificationSourceKindReactionNotificationSourceContacts,
			"a stored name must read back as its source kind");
	TGTestExpectTrue(&outcome,
			[TGReactionNotificationDraft sourceKindForName:@"bogus"] == TDReactionNotificationSourceKindUnknown &&
			[TGReactionNotificationDraft sourceKindForName:nil] == TDReactionNotificationSourceKindUnknown,
			"a name that is not a source, or no name at all, must read as unknown");
	TGTestExpectTrue(&outcome, [TGReactionNotificationDraft nameForSourceKind:TDReactionNotificationSourceKindUnknown] == nil,
			"an unknown source kind must have no name to store");

	return outcome;
}

TGTestOutcome TGReactionNotificationDraftTestInitialStateIsTDLibsStartingState(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGReactionNotificationDraft *draft = [TGReactionNotificationDraft initialState];

	TGTestExpectTrue(&outcome,
			draft.messageSource == TDReactionNotificationSourceKindReactionNotificationSourceContacts &&
			draft.storySource == TDReactionNotificationSourceKindReactionNotificationSourceContacts &&
			draft.pollVoteSource == TDReactionNotificationSourceKindReactionNotificationSourceContacts,
			"every source starts at contacts, the state before any update arrives");
	TGTestExpectEqualLongLong(&outcome, draft.soundId, 0,
			"the starting sound is the default sound");
	TGTestExpectTrue(&outcome, draft.showPreview,
			"the starting state shows previews");

	return outcome;
}

TGTestOutcome TGReactionNotificationDraftTestSettingsRoundTripsEveryField(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGReactionNotificationDraft *first = TGReactionNotificationDraftTestDecoded(TGReactionNotificationDraftTestWire());
	TGReactionNotificationDraft *second = [TGReactionNotificationDraft draftFromSettings:[first settings]];

	TGTestExpectTrue(&outcome,
			[[[first settings] jsonRepresentation] isEqualToDictionary:[[second settings] jsonRepresentation]],
			"every field must survive draft, settings and draft again unchanged");

	return outcome;
}

TGTestOutcome TGReactionNotificationDraftTestUnknownSourceIsWrittenAsNoSource(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGReactionNotificationDraft *draft = TGReactionNotificationDraftTestDecoded(TGReactionNotificationDraftTestWire());
	draft.storySource = TDReactionNotificationSourceKindUnknown;

	TGTestExpectTrue(&outcome, [draft settings].storyReactionSource == nil,
			"an unknown source must be written as no source, not as a guessed one");

	return outcome;
}

TGTestOutcome TGReactionNotificationDraftTestEditingOneSourceLeavesTheRest(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGReactionNotificationDraft *draft = TGReactionNotificationDraftTestDecoded(TGReactionNotificationDraftTestWire());
	draft.storySource = TDReactionNotificationSourceKindReactionNotificationSourceNone;

	TDReactionNotificationSettings *written = [draft settings];
	TGTestExpectTrue(&outcome, written.storyReactionSource.kind == TDReactionNotificationSourceKindReactionNotificationSourceNone,
			"the edited story source must be written");
	TGTestExpectTrue(&outcome,
			written.messageReactionSource.kind == TDReactionNotificationSourceKindReactionNotificationSourceAll &&
			written.pollVoteSource.kind == TDReactionNotificationSourceKindReactionNotificationSourceNone,
			"an edit of the story source must not touch the message or poll sources");
	TGTestExpectEqualLongLong(&outcome, written.soundId, 77,
			"an edit of the story source must not touch the sound");
	TGTestExpectTrue(&outcome, !written.showPreview,
			"an edit of the story source must not touch the preview");

	return outcome;
}
