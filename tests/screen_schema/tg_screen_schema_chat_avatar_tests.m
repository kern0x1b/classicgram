#import "tg_screen_schema_chat_avatar_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"

static TGTableScreen *TGScreenSchemaChatAvatarScreen(int64_t chatId) {
	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Chats" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"chats" header:nil footer:nil];
	[section addRow:[TGTableRow chatAvatarRowWithIdentifier:@"group" title:@"Group" subtitle:nil chatId:chatId action:nil]];
	[screen addSection:section];
	return screen;
}

TGTestOutcome TGScreenSchemaChatAvatarTestRow(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *row = [TGTableRow chatAvatarRowWithIdentifier:@"group" title:@"Group" subtitle:@"Chat" chatId:-100123
		action:nil];
	TGTestExpectTrue(&outcome, row.kind == TGTableRowKindAvatar && row.avatarIsChat && row.avatarChatId == -100123,
		"a chat avatar row keeps its chat id and is an avatar row");
	TGTestExpectTrue(&outcome, row.avatarUserId == 0, "a chat avatar row does not carry a user id");
	TGTableRow *user = [TGTableRow avatarRowWithIdentifier:@"ann" title:@"Ann" subtitle:nil userId:7 action:nil];
	TGTestExpectTrue(&outcome, !user.avatarIsChat && user.avatarUserId == 7,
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
