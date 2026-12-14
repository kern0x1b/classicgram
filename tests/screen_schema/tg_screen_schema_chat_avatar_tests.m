#import "tg_screen_schema_chat_avatar_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"
#import "tg_test_row_image_source.h"

static TGTableScreen *TGScreenSchemaChatAvatarScreen(int64_t chatId) {
	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Chats" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"chats" header:nil footer:nil];
	[section addRow:[[TGTableRow subtitleRowWithIdentifier:@"group" title:@"Group" subtitle:nil action:nil]
		withImageSource:[TGTestRowImageSource sourceWithIdentifier:chatId]]];
	[screen addSection:section];
	return screen;
}

TGTestOutcome TGScreenSchemaChatAvatarTestRow(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *row = [[TGTableRow subtitleRowWithIdentifier:@"group" title:@"Group" subtitle:@"Chat" action:nil]
		withImageSource:[TGTestRowImageSource sourceWithIdentifier:-100123]];
	TGTestExpectTrue(&outcome, row.kind == TGTableRowKindSubtitle && row.imageSource == [TGTestRowImageSource sourceWithIdentifier:-100123],
		"a chat avatar row shows the photo of its chat");
	TGTableRow *user = [[TGTableRow subtitleRowWithIdentifier:@"ann" title:@"Ann" subtitle:nil action:nil]
		withImageSource:[TGTestRowImageSource sourceWithIdentifier:7]];
	TGTestExpectTrue(&outcome, user.imageSource != row.imageSource && user.imageSource == [TGTestRowImageSource sourceWithIdentifier:7],
		"a user avatar row is not a chat avatar row");

	return outcome;
}

TGTestOutcome TGScreenSchemaChatAvatarTestChangesWhenChatChanges(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *before = TGScreenSchemaChatAvatarScreen(-100123);
	TGTableScreen *same = TGScreenSchemaChatAvatarScreen(-100123);
	TGTableScreen *after = TGScreenSchemaChatAvatarScreen(-100456);
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, same, &removed, &inserted, &changed)
		&& changed.count == 0, "a chat avatar row for the same chat is not reloaded");
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, after, &removed, &inserted, &changed)
		&& changed.count == 1, "a chat avatar row whose chat changed is reloaded in place");

	return outcome;
}
