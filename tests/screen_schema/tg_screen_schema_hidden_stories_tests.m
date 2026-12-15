#import "tg_screen_schema_hidden_stories_tests.h"
#import <Foundation/Foundation.h>
#import "TGStoryPeer.h"
#import "TGStrings.h"

TGTestOutcome TGScreenSchemaHiddenStoriesTestNames(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStoryPeer *named = [TGStoryPeer peerWithIdentifier:55 isChat:NO name:@"Alice"];
	TGStoryPeer *unnamed = [TGStoryPeer peerWithIdentifier:56 isChat:NO name:nil];

	TGTestExpectTrue(&outcome, [named.name isEqualToString:@"Alice"], "a named poster keeps its name");
	TGTestExpectTrue(&outcome, [unnamed.name isEqualToString:TGStr_User_DeletedAccount()],
		"a poster with no name reads as a deleted account, not as a blank row");
	TGTestExpectTrue(&outcome, named.identifier == 55, "a poster's sender id is kept as a number");

	return outcome;
}
