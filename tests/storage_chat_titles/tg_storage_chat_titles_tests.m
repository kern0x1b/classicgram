#import "tg_storage_chat_titles_tests.h"
#import "../../src/Utilities/TGStorageChatTitle.h"
#import "TGStrings.h"

TGTestOutcome TGStorageChatTitlesTestNamesAChatByItsResolvedTitle(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *titles = @{@(-100500) : @"Kolos", @(77) : @"Мамуля"};

	TGTestExpectTrue(&outcome, [TGStorageChatRowTitle(-100500, titles) isEqualToString:@"Kolos"],
			"a chat is named by the title the lookup resolved for it");
	TGTestExpectTrue(&outcome, [TGStorageChatRowTitle(77, titles) isEqualToString:@"Мамуля"],
			"a chat with a title of its own keeps it");
	TGTestExpectTrue(&outcome, [TGStorageChatRowTitle(0, titles) isEqualToString:TGStr_Storage_OtherFiles()],
			"the chatless row is named other files");

	return outcome;
}

TGTestOutcome TGStorageChatTitlesTestFallsBackWhenTheTitleIsEmpty(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGStorageChatRowTitle(-100999, @{@(-100999) : @""}) isEqualToString:TGStr_Storage_UnknownChat()],
			"a lookup that came back empty names the chat unknown");
	TGTestExpectTrue(&outcome, [TGStorageChatRowTitle(-100999, @{}) isEqualToString:TGStr_Storage_UnknownChat()],
			"a chat missing from the lookup is named unknown");
	TGTestExpectTrue(&outcome, [TGStorageChatRowTitle(-100999, nil) isEqualToString:TGStr_Storage_UnknownChat()],
			"no lookup at all names the chat unknown, not a crash");

	return outcome;
}
