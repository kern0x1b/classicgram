#import "tg_story_audience_tests.h"
#import "../../src/Utilities/TGStoryAudience.h"

TGTestOutcome TGStoryAudienceTestWhoCanBeLeftOut(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGStoryAudienceAllowsExceptions(TGStoryPrivacyEveryone),
		"a story for everyone can leave people out");
	TGTestExpectTrue(&outcome, TGStoryAudienceAllowsExceptions(TGStoryPrivacyContacts),
		"a story for contacts can leave people out");
	TGTestExpectTrue(&outcome, !TGStoryAudienceAllowsExceptions(TGStoryPrivacyCloseFriends),
		"close friends is already a list, so nothing is left out of it");
	TGTestExpectTrue(&outcome, !TGStoryAudienceAllowsExceptions(TGStoryPrivacySelected),
		"a hand-picked audience names who is in, never who is out");

	return outcome;
}

TGTestOutcome TGStoryAudienceTestWhatSurvivesAChangeOfAudience(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *people = @[ @(11), @(22) ];

	TGTestExpectTrue(&outcome,
		TGStoryAudienceExceptionsAfterChange(TGStoryPrivacyEveryone, TGStoryPrivacyContacts, people) == people,
		"moving between the two audiences that allow exceptions keeps them");
	TGTestExpectTrue(&outcome,
		TGStoryAudienceExceptionsAfterChange(TGStoryPrivacyEveryone, TGStoryPrivacyCloseFriends, people) == nil,
		"an audience that allows no exceptions drops them");
	TGTestExpectTrue(&outcome,
		TGStoryAudienceExceptionsAfterChange(TGStoryPrivacySelected, TGStoryPrivacyEveryone, people) == nil,
		"a hand-picked list never becomes a list of people to hide from");
	TGTestExpectTrue(&outcome,
		TGStoryAudienceExceptionsAfterChange(TGStoryPrivacyEveryone, TGStoryPrivacyEveryone, @[]) == nil,
		"an empty list of exceptions is no list at all");

	return outcome;
}
