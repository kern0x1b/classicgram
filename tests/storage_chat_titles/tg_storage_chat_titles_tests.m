#import "tg_storage_chat_titles_tests.h"
#import "../../src/Utilities/TGStorageChatTitle.h"
#import "TGStrings.h"

static NSString *TGStorageChatTitlesTestTextFor(int64_t chatId, NSDictionary *titles) {
	return TGStorageChatTitleText(TGStorageChatTitleStateFor(chatId, titles), titles[@(chatId)]);
}

TGTestOutcome TGStorageChatTitlesTestNamesAChatByItsResolvedTitle(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *titles = @{@(-100500) : @"Kolos", @(77) : @"Мамуля"};

	TGTestExpectEqualInteger(&outcome, TGStorageChatTitleStateFor(-100500, titles), TGStorageChatTitleStateNamed,
			"a chat the lookup resolved is in the named state");
	TGTestExpectTrue(&outcome, [TGStorageChatTitlesTestTextFor(-100500, titles) isEqualToString:@"Kolos"],
			"a chat is named by the title the lookup resolved for it");
	TGTestExpectTrue(&outcome, [TGStorageChatTitlesTestTextFor(77, titles) isEqualToString:@"Мамуля"],
			"a chat with a title of its own keeps it");
	TGTestExpectEqualInteger(&outcome, TGStorageChatTitleStateFor(0, titles), TGStorageChatTitleStateOtherFiles,
			"the chatless bucket is the other files category, not a chat");
	TGTestExpectTrue(&outcome, [TGStorageChatTitlesTestTextFor(0, titles) isEqualToString:TGStr_Storage_OtherFiles()],
			"the chatless bucket is labelled as the other files category");

	return outcome;
}

TGTestOutcome TGStorageChatTitlesTestMarksAChatWithoutATitleUnavailable(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, TGStorageChatTitleStateFor(-100999, @{@(-100999) : @""}), TGStorageChatTitleStateUnavailable,
			"a lookup that came back empty leaves the chat unavailable");
	TGTestExpectEqualInteger(&outcome, TGStorageChatTitleStateFor(-100999, @{}), TGStorageChatTitleStateUnavailable,
			"a chat missing from the lookup is unavailable");
	TGTestExpectEqualInteger(&outcome, TGStorageChatTitleStateFor(-100999, nil), TGStorageChatTitleStateUnavailable,
			"no lookup at all leaves the chat unavailable, not a crash");
	TGTestExpectTrue(&outcome, [TGStorageChatTitlesTestTextFor(-100999, @{@(-100999) : @""}) isEqualToString:TGStr_Settings_ValueUnavailable()],
			"an unavailable chat is shown as unavailable, not as a made-up name");

	return outcome;
}
