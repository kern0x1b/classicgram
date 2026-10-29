#import "tg_search_chat_hits_tests.h"
#import "../../src/Screens/Search/TGSearchChatHits.h"

static NSDictionary *TGSearchChatHitsTestRow(int64_t chatId, NSString *title) {
	return @{@"title" : title, @"subtitle" : @"", @"chatId" : @(chatId)};
}

TGTestOutcome TGSearchChatHitsTestLocalHitsComeFirst(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *local = @[ TGSearchChatHitsTestRow(1, @"Alpha"), TGSearchChatHitsTestRow(2, @"Beta") ];
	NSArray *existing = @[ TGSearchChatHitsTestRow(3, @"Gamma") ];
	NSArray *merged = TGSearchChatHitsMerged(local, existing);

	TGTestExpectEqualInteger(&outcome, (NSInteger)merged.count, 3,
			"every distinct chat from both sources must reach the list");
	TGTestExpectTrue(&outcome, [merged[0][@"title"] isEqualToString:@"Alpha"] &&
			[merged[1][@"title"] isEqualToString:@"Beta"] &&
			[merged[2][@"title"] isEqualToString:@"Gamma"],
			"the local search is listed first, then the server hits that were added to it");

	return outcome;
}

TGTestOutcome TGSearchChatHitsTestAChatAppearsOnceWhenBothSearchesFindIt(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *local = @[ TGSearchChatHitsTestRow(7, @"Local name") ];
	NSArray *existing = @[ TGSearchChatHitsTestRow(7, @"Server name"), TGSearchChatHitsTestRow(8, @"Other") ];
	NSArray *merged = TGSearchChatHitsMerged(local, existing);

	TGTestExpectEqualInteger(&outcome, (NSInteger)merged.count, 2,
			"a chat the local search and the server both return must be listed once, not twice");
	TGTestExpectTrue(&outcome, [merged[0][@"title"] isEqualToString:@"Local name"],
			"the local row wins for a chat both searches return, so a late server row cannot overwrite it");

	return outcome;
}

TGTestOutcome TGSearchChatHitsTestAnEmptyLocalListKeepsTheExistingHits(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *existing = @[ TGSearchChatHitsTestRow(4, @"Kept") ];
	NSArray *merged = TGSearchChatHitsMerged(@[], existing);

	TGTestExpectEqualInteger(&outcome, (NSInteger)merged.count, 1,
			"when the local search finds nothing the server hits must survive, not be cleared");
	TGTestExpectTrue(&outcome, [merged[0][@"title"] isEqualToString:@"Kept"],
			"and they keep their own row");

	return outcome;
}

TGTestOutcome TGSearchChatHitsTestARowWithoutAChatIdIsDropped(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *local = @[ @{@"title" : @"No id"}, TGSearchChatHitsTestRow(9, @"Real") ];
	NSArray *merged = TGSearchChatHitsMerged(local, @[]);

	TGTestExpectEqualInteger(&outcome, (NSInteger)merged.count, 1,
			"a row that names no chat cannot be opened, so it must not reach the list");
	TGTestExpectTrue(&outcome, [merged[0][@"title"] isEqualToString:@"Real"],
			"and the rows that name a chat are kept");

	return outcome;
}
