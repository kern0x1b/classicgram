#import "tg_flatten_chat_list_tests.h"
#import "TDFixtures.h"
#import "../../src/Wire/Flatten/TGFlattenChatList.h"
#import "TGDecodeFault.h"
#import "../../src/TDLibClient/TGChatDerivation.h"
#import "TDChat.h"
#import "TDChatFolder.h"
#import "TDChatFolderInviteLink.h"
#import "TDChatFolderIcon.h"
#import "TDChatFolderInviteLinkInfo.h"
#import "TDChatFolderName.h"
#import "TDChatList.h"
#import "TDChatListFolder.h"
#import "TDChatListMain.h"
#import "TDFormattedText.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenChatListTestChatListToTDRoundTripsMain(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatList *object = TGChatListToTD(TGChatListMain);

	TGTestExpectEqualInteger(&outcome, object.kind, TDChatListKindChatListMain,
		"TGChatListMain must serialise to a chatListMain TDLib object");
	TGChatListId listId = 0;
	TGTestExpectTrue(&outcome, TGChatListIdFromTD(object, &listId) && listId == TGChatListMain,
		"a chatListMain object must round-trip back to TGChatListMain");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestChatListToTDRoundTripsArchive(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatList *object = TGChatListToTD(TGChatListArchive);

	TGTestExpectEqualInteger(&outcome, object.kind, TDChatListKindChatListArchive,
		"TGChatListArchive must serialise to a chatListArchive TDLib object");
	TGChatListId listId = 0;
	TGTestExpectTrue(&outcome, TGChatListIdFromTD(object, &listId) && listId == TGChatListArchive,
		"a chatListArchive object must round-trip back to TGChatListArchive");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestChatListToTDRoundTripsFolder(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatListId folderId = 5;
	TDChatList *object = TGChatListToTD(folderId);

	TGTestExpectEqualInteger(&outcome, object.kind, TDChatListKindChatListFolder,
		"a positive chat list id must serialise to a chatListFolder TDLib object");
	TGTestExpectEqualInteger(&outcome, ((TDChatListFolder *)object).chatFolderId, folderId,
		"the chatListFolder object must carry the folder id verbatim");
	TGChatListId listId = 0;
	TGTestExpectTrue(&outcome, TGChatListIdFromTD(object, &listId) && listId == folderId,
		"a chatListFolder object must round-trip back to its original folder id");
	[TGDecodeFault clear];
	TGTestExpectTrue(&outcome, !TGChatListIdFromTD(nil, &listId),
		"a nil chat list has no id and is not read as TGChatListMain");
	TGTestExpectEqualInteger(&outcome, [[TGDecodeFault recentFaults] count], 1,
		"a nil chat list is reported as one decode fault");
	[TGDecodeFault clear];

	return outcome;
}

TGTestOutcome TGFlattenChatListTestChatListIdFromTDReadsUpdates(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatList *folder = [TDChatList objectWithJSON:TDFixtureJSON(@"chatListFolder", @{
		@"chat_folder_id" : @(7)})];
	TGChatListId listId = 0;
	TGTestExpectTrue(&outcome, TGChatListIdFromTD(folder, &listId) && listId == 7,
		"an update's chatListFolder must still read its folder id");

	[TGDecodeFault clear];
	TDChatList *unknown = [TDChatList objectWithJSON:@{@"@type" : @"chatListSomethingElse"}];
	TGTestExpectTrue(&outcome, !TGChatListIdFromTD(unknown, &listId),
		"an unrecognised chat list is not read as TGChatListMain");
	TGTestExpectTrue(&outcome, !TGChatListIdFromTD([TDChatList objectWithJSON:nil], &listId),
		"a nil chat list is not read as TGChatListMain");
	TGTestExpectEqualInteger(&outcome, [[TGDecodeFault recentFaults] count], 1,
		"unreadable chat lists share one fault record, as they report the same type and reason");
	TGTestExpectEqualInteger(&outcome, [[TGDecodeFault recentFaults] firstObject].count, 2,
		"each unreadable chat list is counted as a decode fault");
	[TGDecodeFault clear];

	return outcome;
}

TGTestOutcome TGFlattenChatListTestUnreadContributionReturnsRawCountWhenPositive(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *unmarked = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"unread_count" : @(5),
		@"is_marked_as_unread" : @NO})];
	TGTestExpectEqualInteger(&outcome, TGChatUnreadContribution(unmarked), 5,
		"a chat with a genuine positive unread count must contribute that count unchanged");

	TDChat *markedAndUnread = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"unread_count" : @(3),
		@"is_marked_as_unread" : @YES})];
	TGTestExpectEqualInteger(&outcome, TGChatUnreadContribution(markedAndUnread), 3,
		"a chat that is both marked-unread and has a real unread count must contribute the real count, not 1");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestUnreadContributionReturnsOneForMarkedUnreadZeroCount(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *markedZero = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"unread_count" : @(0),
		@"is_marked_as_unread" : @YES})];
	TGTestExpectEqualInteger(&outcome, TGChatUnreadContribution(markedZero), 1,
		"a chat marked as unread with zero real unread messages must still contribute 1, like a genuinely-unread chat would");

	TDChat *missingUnreadKey = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"is_marked_as_unread" : @YES})];
	TGTestExpectEqualInteger(&outcome, TGChatUnreadContribution(missingUnreadKey), 1,
		"a marked-unread chat with no unread count at all must be treated the same as an explicit zero count");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestUnreadContributionReturnsZeroWhenNeitherUnreadNorMarked(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *quiet = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"unread_count" : @(0),
		@"is_marked_as_unread" : @NO})];
	TGTestExpectEqualInteger(&outcome, TGChatUnreadContribution(quiet), 0,
		"a chat with no real unread messages and no manual mark must contribute nothing");

	TDChat *bare = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{})];
	TGTestExpectEqualInteger(&outcome, TGChatUnreadContribution(bare), 0,
		"a chat carrying neither count must contribute nothing, not crash");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestUnreadContributionHandlesNilChat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, TGChatUnreadContribution(nil), 0,
		"a nil chat must contribute nothing, not crash");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionExcludesMutedChatWithNoUnreadMention(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatFolder *folder = [TDChatFolder objectWithJSON:TDFixtureJSON(@"chatFolder", @{ @"exclude_muted" : @YES})];
	TDChat *chat = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"unread_mention_count" : @(0)})];

	TGTestExpectTrue(&outcome, !TGChatFolderExclusionAllows(folder, chat, YES),
		"a muted chat with no unread mention must be excluded when excludeMuted is set");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionKeepsMutedChatWithUnreadMention(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatFolder *folder = [TDChatFolder objectWithJSON:TDFixtureJSON(@"chatFolder", @{ @"exclude_muted" : @YES})];
	TDChat *chat = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"unread_mention_count" : @(1)})];

	TGTestExpectTrue(&outcome, TGChatFolderExclusionAllows(folder, chat, YES),
		"a muted chat with an unread mention must not be excluded, matching TDLib's has_unread_mentions_ override");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionExcludesReadChatWithNoUnreadMention(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatFolder *folder = [TDChatFolder objectWithJSON:TDFixtureJSON(@"chatFolder", @{ @"exclude_read" : @YES})];
	TDChat *chat = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"unread_count" : @(0),
		@"is_marked_as_unread" : @NO,
		@"unread_mention_count" : @(0)})];

	TGTestExpectTrue(&outcome, !TGChatFolderExclusionAllows(folder, chat, NO),
		"a read chat with no unread mention must be excluded when excludeRead is set");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionKeepsReadChatWithUnreadMention(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatFolder *folder = [TDChatFolder objectWithJSON:TDFixtureJSON(@"chatFolder", @{ @"exclude_read" : @YES})];
	TDChat *chat = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"unread_count" : @(0),
		@"is_marked_as_unread" : @NO,
		@"unread_mention_count" : @(2)})];

	TGTestExpectTrue(&outcome, TGChatFolderExclusionAllows(folder, chat, NO),
		"a read chat with an unread mention must not be excluded, matching TDLib's has_unread_mentions_ override");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionArchivedIsNeverOverriddenByUnreadMention(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatFolder *folder = [TDChatFolder objectWithJSON:TDFixtureJSON(@"chatFolder", @{ @"exclude_archived" : @YES})];
	TDChat *chat = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"unread_mention_count" : @(5),
		@"positions" : @[ TDFixtureJSON(@"chatPosition", @{
			@"list" : TDFixtureJSON(@"chatListArchive", @{}),
			@"order" : @"1",
			@"is_pinned" : @NO}) ]})];

	TGTestExpectTrue(&outcome, !TGChatFolderExclusionAllows(folder, chat, NO),
		"excludeArchived must still exclude an archived chat even when it has an unread mention, "
		"since TDLib's has_unread_mentions_ override applies only to exclude_muted and exclude_read");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionAllowsNonExcludedChat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatFolder *folder = [TDChatFolder objectWithJSON:TDFixtureJSON(@"chatFolder", @{
		@"exclude_muted" : @YES,
		@"exclude_read" : @YES,
		@"exclude_archived" : @YES})];
	TDChat *chat = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"unread_count" : @(3),
		@"is_marked_as_unread" : @NO,
		@"unread_mention_count" : @(0)})];

	TGTestExpectTrue(&outcome, TGChatFolderExclusionAllows(folder, chat, NO),
		"a chat that trips none of the exclusion rules must be allowed");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionHandlesNilChat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGChatFolderExclusionAllows(nil, nil, NO),
		"a nil folder and chat must not be excluded, not crash");
	TDChatFolder *muting = [TDChatFolder objectWithJSON:TDFixtureJSON(@"chatFolder", @{ @"exclude_muted" : @YES})];
	TGTestExpectTrue(&outcome, TGChatFolderExclusionAllows(muting, nil, YES),
		"a nil chat must not be excluded, not crash");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderNameForTitleKeepsTheServersEntities(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatFolderName *wireName = [TDChatFolderName objectWithJSON:TDFixtureJSON(@"chatFolderName", @{
		@"text" : TDFixtureJSON(@"formattedText", @{
			@"text" : @"Work",
			@"entities" : @[ TDFixtureJSON(@"textEntity", @{
				@"offset" : @0,
				@"length" : @1,
				@"type" : TDFixtureJSON(@"textEntityTypeBold", @{})}) ]}),
		@"animate_custom_emoji" : @YES})];

	TDChatFolderName *unchanged = TGChatFolderNameForTitle(wireName, @"Work");
	TGTestExpectTrue(&outcome, unchanged == wireName,
		"a title the user did not retype is sent back exactly as the server sent it, entities and animation flag included");
	TGTestExpectEqualInteger(&outcome, unchanged.text.entities.count, 1,
		"the entities of the server's name survive when the title is unchanged");

	TDChatFolderName *renamed = TGChatFolderNameForTitle(wireName, @"Office");
	TGTestExpectTrue(&outcome, [renamed.text.text isEqualToString:@"Office"],
		"a retyped title is what gets sent");
	TGTestExpectEqualInteger(&outcome, renamed.text.entities.count, 0,
		"entities of the old name do not survive a rename, their offsets no longer mean anything");
	TGTestExpectTrue(&outcome, !renamed.animateCustomEmoji,
		"a renamed folder carries no animation flag, having no custom emoji left to animate");

	TDChatFolderName *fresh = TGChatFolderNameForTitle(nil, @"New");
	TGTestExpectTrue(&outcome, [fresh.text.text isEqualToString:@"New"],
		"a folder being created has no server name to preserve");

	TDChatFolderName *empty = TGChatFolderNameForTitle(nil, nil);
	TGTestExpectTrue(&outcome, [empty.text.text isEqualToString:@""],
		"no title at all is an empty name, not nil in the request");

	TDChatFolderName *wrongType = TGChatFolderNameForTitle((TDChatFolderName *)@"x", @"Work");
	TGTestExpectTrue(&outcome, [wrongType.text.text isEqualToString:@"Work"],
		"a name of the wrong type must not be sent back as one");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderFlagsAndChatIdsReadAndWriteTheDraft(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatFolder *folder = [TDChatFolder objectWithJSON:TDFixtureJSON(@"chatFolder", @{
		@"name" : TDFixtureJSON(@"chatFolderName", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Work", @"entities" : @[]}),
			@"animate_custom_emoji" : @NO}),
		@"icon" : TDFixtureJSON(@"chatFolderIcon", @{ @"name" : @"Work"}),
		@"color_id" : @3,
		@"is_shareable" : @NO,
		@"pinned_chat_ids" : @[ @1 ],
		@"included_chat_ids" : @[ @2, @3 ],
		@"excluded_chat_ids" : @[ @4 ],
		@"exclude_muted" : @YES,
		@"exclude_read" : @NO,
		@"exclude_archived" : @NO,
		@"include_contacts" : @YES,
		@"include_non_contacts" : @NO,
		@"include_bots" : @NO,
		@"include_groups" : @YES,
		@"include_channels" : @NO})];

	TGTestExpectTrue(&outcome, TGChatFolderFlag(folder, @"excludeMuted"),
		"a flag the server set reads as set");
	TGTestExpectTrue(&outcome, !TGChatFolderFlag(folder, @"excludeRead"),
		"a flag the server left out reads as clear");
	TGTestExpectTrue(&outcome, TGChatFolderFlag(folder, @"includeContacts") && !TGChatFolderFlag(folder, @"includeNonContacts"),
		"the contact flags read as the server set them");
	TGTestExpectTrue(&outcome, TGChatFolderFlag(folder, @"includeGroups") && !TGChatFolderFlag(folder, @"includeChannels"),
		"the chat type flags read as the server set them");
	TGTestExpectTrue(&outcome, !TGChatFolderFlag(folder, @"noSuchFlag"),
		"an unknown flag key reads as clear, not crash");

	TDChatFolder *bots = TGChatFolderWithFlag(folder, @"includeBots", YES);
	TGTestExpectTrue(&outcome, bots.includeBots && bots.excludeMuted && bots.includeGroups,
		"setting a flag keeps the folder's other flags");
	TGTestExpectTrue(&outcome, !folder.includeBots,
		"setting a flag returns a copy and leaves the draft it was given untouched");

	TGTestExpectEqualInteger(&outcome, TGChatFolderChatIds(folder, @"includedChatIds").count, 2,
		"the included chat ids read back in full");
	TDChatFolder *picked = TGChatFolderWithChatIds(folder, @"excludedChatIds", @[ @5, @6 ]);
	TGTestExpectEqualInteger(&outcome, picked.excludedChatIds.count, 2,
		"setting the excluded chat ids replaces them");
	TGTestExpectEqualInteger(&outcome, picked.includedChatIds.count, 2,
		"setting one list of chat ids leaves the other list alone");
	TGTestExpectEqualInteger(&outcome, TGChatFolderChatIds(folder, @"noSuchList").count, 0,
		"an unknown list key reads as empty, not crash");

	TDChatFolder *empty = TGChatFolderEmpty();
	TGTestExpectEqualInteger(&outcome, empty.colorId, -1,
		"a folder being created has no colour, so the editor shows none selected");
	TGTestExpectTrue(&outcome, [empty.icon.name isEqualToString:@""] && !TGChatFolderFlag(empty, @"includeBots"),
		"a folder being created has an empty icon and no filters set");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestDetailRowReadsDraftPinAndMute(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"id" : @7,
		@"title" : @"Chat",
		@"unread_count" : @4,
		@"is_marked_as_unread" : @NO,
		@"draft_message" : TDFixtureJSON(@"draftMessage", @{
			@"content" : TDFixtureJSON(@"draftMessageContentText", @{
				@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"half written", @"entities" : @[]})})}),
		@"positions" : @[ TDFixtureJSON(@"chatPosition", @{
			@"list" : TDFixtureJSON(@"chatListMain", @{}),
			@"order" : @"1",
			@"is_pinned" : @YES}) ],
		@"notification_settings" : TDFixtureJSON(@"chatNotificationSettings", @{ @"mute_for" : @60})})];

	TGTestExpectTrue(&outcome, [TGChatDraftText(chat) isEqualToString:@"half written"],
		"the row carries the plain text of a text draft");
	TGTestExpectEqualInteger(&outcome, chat.unreadCount, 4,
		"the row carries the unread count");
	TGTestExpectTrue(&outcome, TGChatIsPinnedInMain(chat),
		"a chat pinned in the main list is pinned in the row");
	TGTestExpectTrue(&outcome, TGChatIsMuted(chat, 0),
		"a chat with a mute duration is muted in the row");
	TGTestExpectTrue(&outcome, !TGChatIsPublicServiceAnnouncement(chat),
		"a chat with no special source is not a public service announcement");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestDetailRowReadsPublicServiceAnnouncement(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"id" : @8,
		@"positions" : @[ TDFixtureJSON(@"chatPosition", @{
			@"list" : TDFixtureJSON(@"chatListArchive", @{}),
			@"order" : @"2",
			@"is_pinned" : @YES,
			@"source" : TDFixtureJSON(@"chatSourcePublicServiceAnnouncement", @{
				@"type" : @"welcome",
				@"text" : @"Hello from the service"})}) ]})];

	TGTestExpectTrue(&outcome, !TGChatIsPinnedInMain(chat),
		"a pin in the archive does not count as pinned in the main list");
	TGTestExpectTrue(&outcome, TGChatIsPublicServiceAnnouncement(chat),
		"a public service announcement is recognised as one");
	TGTestExpectTrue(&outcome, [TGChatPublicServiceAnnouncementText(chat) isEqualToString:@"Hello from the service"],
		"the announcement's text is carried by the chat");
	TGTestExpectTrue(&outcome, !TGChatIsPublicServiceAnnouncement(nil),
		"no chat is not an announcement");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestTheBadgeCountsWhatTheSettingsSay(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<TDChat *> *chats = @[
		[TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
			@"id" : @1,
			@"unread_count" : @3})],
		[TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
			@"id" : @2,
			@"unread_count" : @7})],
		[TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
			@"id" : @3,
			@"unread_count" : @0,
			@"is_marked_as_unread" : @YES})],
		[TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
			@"id" : @4,
			@"unread_count" : @0})],
	];
	BOOL (^isMuted)(TDChat *) = ^BOOL(TDChat *chat) {
		return chat.identifier == 2;
	};

	TGTestExpectEqualInteger(&outcome, TGChatUnreadBadgeCount(chats, YES, NO, isMuted), 2,
		"counting chats without the muted ones: the one with three unread and the one marked "
		"unread by hand");
	TGTestExpectEqualInteger(&outcome, TGChatUnreadBadgeCount(chats, YES, YES, isMuted), 3,
		"including muted adds the muted chat, still as one chat");
	TGTestExpectEqualInteger(&outcome, TGChatUnreadBadgeCount(chats, NO, NO, isMuted), 4,
		"counting messages: three unread plus the one a hand-marked chat contributes");
	TGTestExpectEqualInteger(&outcome, TGChatUnreadBadgeCount(chats, NO, YES, isMuted), 11,
		"counting messages including muted adds that chat's seven");

	TGTestExpectEqualInteger(&outcome, TGChatUnreadBadgeCount(@[], YES, YES, isMuted), 0,
		"no chats, no badge");

	return outcome;
}
