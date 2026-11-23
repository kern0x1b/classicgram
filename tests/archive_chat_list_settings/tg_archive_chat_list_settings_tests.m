#import "tg_archive_chat_list_settings_tests.h"
#import "TDFixtures.h"
#import "../../src/Utilities/TGArchiveChatListSettings.h"
#import "TDArchiveChatListSettings.h"

static NSDictionary *TGArchiveChatListSettingsTestWire(BOOL unknownSenders, BOOL unmutedChats, BOOL folderChats) {
	return TDFixtureJSON(@"archiveChatListSettings", @{
		@"archive_and_mute_new_chats_from_unknown_users" : @(unknownSenders),
		@"keep_unmuted_chats_archived" : @(unmutedChats),
		@"keep_chats_from_folders_archived" : @(folderChats),
	});
}

TGTestOutcome TGArchiveChatListSettingsTestDecodeReadsEveryField(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDArchiveChatListSettings *settings = [TDArchiveChatListSettings objectWithJSON:TGArchiveChatListSettingsTestWire(YES, NO, YES)];

	TGTestExpectTrue(&outcome, settings != nil,
			"a well-formed archiveChatListSettings must decode");
	TGTestExpectTrue(&outcome, settings.archiveAndMuteNewChatsFromUnknownUsers,
			"archive_and_mute_new_chats_from_unknown_users must decode");
	TGTestExpectTrue(&outcome, !settings.keepUnmutedChatsArchived,
			"keep_unmuted_chats_archived must decode");
	TGTestExpectTrue(&outcome, settings.keepChatsFromFoldersArchived,
			"keep_chats_from_folders_archived must decode");

	return outcome;
}

TGTestOutcome TGArchiveChatListSettingsTestDecodeOfAnotherTypeIsRejected(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *wire = [TGArchiveChatListSettingsTestWire(YES, NO, YES) mutableCopy];
	wire[@"@type"] = @"chatNotificationSettings";

	TGTestExpectTrue(&outcome, [TDArchiveChatListSettings objectWithJSON:wire] == nil,
			"an object of another TDLib type must not decode into archive settings");

	return outcome;
}

TGTestOutcome TGArchiveChatListSettingsTestEachFlagChangesOnlyItsOwnField(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDArchiveChatListSettings *current = [TDArchiveChatListSettings objectWithJSON:TGArchiveChatListSettingsTestWire(YES, NO, YES)];

	TDArchiveChatListSettings *unknownOff = TGArchiveChatListSettingsWithFlag(current, TGArchiveChatListFlagUnknownSenders, NO);
	TGTestExpectTrue(&outcome, !unknownOff.archiveAndMuteNewChatsFromUnknownUsers && !unknownOff.keepUnmutedChatsArchived && unknownOff.keepChatsFromFoldersArchived,
			"turning off the unknown-senders flag must change only that field");

	TDArchiveChatListSettings *unmutedOn = TGArchiveChatListSettingsWithFlag(current, TGArchiveChatListFlagUnmutedChats, YES);
	TGTestExpectTrue(&outcome, unmutedOn.archiveAndMuteNewChatsFromUnknownUsers && unmutedOn.keepUnmutedChatsArchived && unmutedOn.keepChatsFromFoldersArchived,
			"turning on the unmuted-chats flag must change only that field");

	TDArchiveChatListSettings *folderOff = TGArchiveChatListSettingsWithFlag(current, TGArchiveChatListFlagFolderChats, NO);
	TGTestExpectTrue(&outcome, folderOff.archiveAndMuteNewChatsFromUnknownUsers && !folderOff.keepUnmutedChatsArchived && !folderOff.keepChatsFromFoldersArchived,
			"turning off the folder-chats flag must change only that field");

	TGTestExpectTrue(&outcome, [current.jsonRepresentation isEqualToDictionary:[TDArchiveChatListSettings objectWithJSON:TGArchiveChatListSettingsTestWire(YES, NO, YES)].jsonRepresentation],
			"building a changed copy must leave the current settings untouched");

	return outcome;
}

TGTestOutcome TGArchiveChatListSettingsTestWrittenJSONUsesTDLibFieldNames(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDArchiveChatListSettings *current = [TDArchiveChatListSettings objectWithJSON:TGArchiveChatListSettingsTestWire(NO, NO, NO)];
	TDArchiveChatListSettings *edited = TGArchiveChatListSettingsWithFlag(current, TGArchiveChatListFlagUnmutedChats, YES);
	NSDictionary *written = [edited jsonRepresentation];

	TGTestExpectTrue(&outcome, [written[@"@type"] isEqualToString:@"archiveChatListSettings"],
			"the written settings must carry their TDLib type");
	TGTestExpectTrue(&outcome, [written[@"keep_unmuted_chats_archived"] boolValue] && ![written[@"archive_and_mute_new_chats_from_unknown_users"] boolValue],
			"the written settings must use TDLib field names with the edited value");

	return outcome;
}
