#import "tg_story_viewer_tests.h"
#import "../../src/TDLibClient/TGStoryViewer.h"
#import "../../src/Screens/Stories/TGStoryViewersFields.h"

TGTestOutcome TGStoryViewerTestTitleCarriesReaction(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStoryViewer *reacted = [TGStoryViewer viewerWithIdentifier:1001 name:@"Alice" emoji:@"🔥" date:1700000000];
	TGStoryViewer *silent = [TGStoryViewer viewerWithIdentifier:1002 name:@"Bob" emoji:nil date:1700000000];

	TGTestExpectTrue(&outcome, [TGStoryViewersTitle(reacted) isEqualToString:@"Alice  🔥"],
			"a viewer with a reaction shows it after the name");
	TGTestExpectTrue(&outcome, [TGStoryViewersTitle(silent) isEqualToString:@"Bob"],
			"a viewer without a reaction shows only the name");
	TGTestExpectTrue(&outcome, [TGStoryViewersSubtitle(silent) length] > 0,
			"a viewer's subtitle is the age of the view");

	return outcome;
}
