#import "tg_flatten_chat_list_tests.h"
#import "../../src/Wire/Flatten/TGFlattenChatList.h"
#import "TDChat.h"
#import "TDChatFolder.h"
#import "TDChatFolderInviteLink.h"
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
	TGTestExpectEqualInteger(&outcome, TGChatListIdFromTD(object), TGChatListMain,
			"a chatListMain object must round-trip back to TGChatListMain");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestChatListToTDRoundTripsArchive(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatList *object = TGChatListToTD(TGChatListArchive);

	TGTestExpectEqualInteger(&outcome, object.kind, TDChatListKindChatListArchive,
			"TGChatListArchive must serialise to a chatListArchive TDLib object");
	TGTestExpectEqualInteger(&outcome, TGChatListIdFromTD(object), TGChatListArchive,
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
	TGTestExpectEqualInteger(&outcome, TGChatListIdFromTD(object), folderId,
			"a chatListFolder object must round-trip back to its original folder id");
	TGTestExpectEqualInteger(&outcome, TGChatListIdFromTD(nil), TGChatListMain,
			"a nil chat list must fall back to TGChatListMain, not crash");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestChatListIdFromObjectStillReadsUpdates(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *folder = @{@"@type" : @"chatListFolder", @"chat_folder_id" : @(7)};
	TGTestExpectEqualInteger(&outcome, TGChatListIdFromObject(folder), 7,
			"an update's chatListFolder dictionary must still read its folder id");

	NSDictionary *unknown = @{@"@type" : @"chatListSomethingElse"};
	TGTestExpectEqualInteger(&outcome, TGChatListIdFromObject(unknown), TGChatListMain,
			"an unrecognised chat list object must fall back to TGChatListMain");
	TGTestExpectEqualInteger(&outcome, TGChatListIdFromObject(nil), TGChatListMain,
			"a nil chat list object must fall back to TGChatListMain, not crash");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestUnreadContributionReturnsRawCountWhenPositive(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *unmarked = @{@"unread" : @(5), @"markedUnread" : @(NO)};
	TGTestExpectEqualInteger(&outcome, TGUnreadContributionForChatRow(unmarked), 5,
			"a chat with a genuine positive unread count must contribute that count unchanged");

	NSDictionary *markedAndUnread = @{@"unread" : @(3), @"markedUnread" : @(YES)};
	TGTestExpectEqualInteger(&outcome, TGUnreadContributionForChatRow(markedAndUnread), 3,
			"a chat that is both marked-unread and has a real unread count must contribute the real count, not 1");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestUnreadContributionReturnsOneForMarkedUnreadZeroCount(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *markedZero = @{@"unread" : @(0), @"markedUnread" : @(YES)};
	TGTestExpectEqualInteger(&outcome, TGUnreadContributionForChatRow(markedZero), 1,
			"a chat marked as unread with zero real unread messages must still contribute 1, like a genuinely-unread chat would");

	NSDictionary *missingUnreadKey = @{@"markedUnread" : @(YES)};
	TGTestExpectEqualInteger(&outcome, TGUnreadContributionForChatRow(missingUnreadKey), 1,
			"a marked-unread chat with no unread key at all must be treated the same as an explicit zero count");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestUnreadContributionReturnsZeroWhenNeitherUnreadNorMarked(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *quiet = @{@"unread" : @(0), @"markedUnread" : @(NO)};
	TGTestExpectEqualInteger(&outcome, TGUnreadContributionForChatRow(quiet), 0,
			"a chat with no real unread messages and no manual mark must contribute nothing");

	NSDictionary *empty = @{};
	TGTestExpectEqualInteger(&outcome, TGUnreadContributionForChatRow(empty), 0,
			"a row missing both keys entirely must contribute nothing, not crash");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestUnreadContributionHandlesNonDictionaryInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, TGUnreadContributionForChatRow(nil), 0,
			"a nil chat row must contribute nothing, not crash");
	TGTestExpectEqualInteger(&outcome, TGUnreadContributionForChatRow((id)@"not a dictionary"), 0,
			"a chat row that is not a dictionary must contribute nothing, not crash");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionExcludesMutedChatWithNoUnreadMention(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *folder = @{@"excludeMuted" : @(YES)};
	NSDictionary *chat = @{@"isMuted" : @(YES), @"unreadMentionCount" : @(0)};

	TGTestExpectTrue(&outcome, !TGChatFolderExclusionAllowsChat(folder, chat),
			"a muted chat with no unread mention must be excluded when excludeMuted is set");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionKeepsMutedChatWithUnreadMention(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *folder = @{@"excludeMuted" : @(YES)};
	NSDictionary *chat = @{@"isMuted" : @(YES), @"unreadMentionCount" : @(1)};

	TGTestExpectTrue(&outcome, TGChatFolderExclusionAllowsChat(folder, chat),
			"a muted chat with an unread mention must not be excluded, matching TDLib's has_unread_mentions_ override");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionExcludesReadChatWithNoUnreadMention(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *folder = @{@"excludeRead" : @(YES)};
	NSDictionary *chat = @{@"unread" : @(0), @"markedUnread" : @(NO), @"unreadMentionCount" : @(0)};

	TGTestExpectTrue(&outcome, !TGChatFolderExclusionAllowsChat(folder, chat),
			"a read chat with no unread mention must be excluded when excludeRead is set");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionKeepsReadChatWithUnreadMention(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *folder = @{@"excludeRead" : @(YES)};
	NSDictionary *chat = @{@"unread" : @(0), @"markedUnread" : @(NO), @"unreadMentionCount" : @(2)};

	TGTestExpectTrue(&outcome, TGChatFolderExclusionAllowsChat(folder, chat),
			"a read chat with an unread mention must not be excluded, matching TDLib's has_unread_mentions_ override");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionArchivedIsNeverOverriddenByUnreadMention(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *folder = @{@"excludeArchived" : @(YES)};
	NSDictionary *chat = @{@"archiveOrder" : @(1), @"unreadMentionCount" : @(5)};

	TGTestExpectTrue(&outcome, !TGChatFolderExclusionAllowsChat(folder, chat),
			"excludeArchived must still exclude an archived chat even when it has an unread mention, "
			"since TDLib's has_unread_mentions_ override applies only to exclude_muted and exclude_read");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionAllowsNonExcludedChat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *folder = @{@"excludeMuted" : @(YES), @"excludeRead" : @(YES), @"excludeArchived" : @(YES)};
	NSDictionary *chat = @{@"isMuted" : @(NO), @"unread" : @(3), @"markedUnread" : @(NO),
		@"archiveOrder" : @(0), @"unreadMentionCount" : @(0)};

	TGTestExpectTrue(&outcome, TGChatFolderExclusionAllowsChat(folder, chat),
			"a chat that trips none of the exclusion rules must be allowed");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderExclusionHandlesNonDictionaryInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGChatFolderExclusionAllowsChat(nil, nil),
			"a nil folder and chat must not be excluded, not crash");
	TGTestExpectTrue(&outcome, TGChatFolderExclusionAllowsChat((id)@"not a dictionary", @{}),
			"a non-dictionary folder must not be excluded, not crash");
	TGTestExpectTrue(&outcome, TGChatFolderExclusionAllowsChat(@{}, (id)@"not a dictionary"),
			"a non-dictionary chat must not be excluded, not crash");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderNameForTitleKeepsTheServersEntities(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatFolderName *wireName = [TDChatFolderName objectWithJSON:@{@"@type" : @"chatFolderName",
		@"text" : @{@"@type" : @"formattedText",
			@"text" : @"Work",
			@"entities" : @[ @{@"@type" : @"textEntity", @"offset" : @0, @"length" : @1,
				@"type" : @{@"@type" : @"textEntityTypeBold"}} ]},
		@"animate_custom_emoji" : @YES}];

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

TGTestOutcome TGFlattenChatListTestFolderRowReadsTheServersFolder(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatFolder *folder = [TDChatFolder objectWithJSON:@{@"@type" : @"chatFolder",
		@"name" : @{@"@type" : @"chatFolderName",
			@"text" : @{@"@type" : @"formattedText", @"text" : @"Work", @"entities" : @[]},
			@"animate_custom_emoji" : @NO},
		@"icon" : @{@"@type" : @"chatFolderIcon", @"name" : @"Work"},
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
		@"include_channels" : @NO}];

	NSDictionary *row = TGChatFolderRow(folder, @9);

	TGTestExpectTrue(&outcome, [row[@"id"] isEqualToNumber:@9],
			"the row carries the folder id it was read for");
	TGTestExpectTrue(&outcome, [row[@"title"] isEqualToString:@"Work"],
			"the row's title is the folder's plain name");
	TGTestExpectTrue(&outcome, [row[@"icon"] isEqualToString:@"Work"],
			"the row's icon is the folder's icon name");
	TGTestExpectEqualInteger(&outcome, [row[@"colorId"] integerValue], 3,
			"the row keeps the folder's colour");
	TGTestExpectTrue(&outcome, row[@"wireName"] == folder.name,
			"the row keeps the server's name object so a later save can reuse its entities");
	TGTestExpectEqualInteger(&outcome, [row[@"pinnedChatIds"] count], 1,
			"the row lists the pinned chats");
	TGTestExpectEqualInteger(&outcome, [row[@"includedChatIds"] count], 2,
			"the row lists the included chats");
	TGTestExpectEqualInteger(&outcome, [row[@"excludedChatIds"] count], 1,
			"the row lists the excluded chats");
	TGTestExpectTrue(&outcome, [row[@"excludeMuted"] boolValue],
			"the row reports excludeMuted as the server set it");
	TGTestExpectTrue(&outcome, [row[@"includeContacts"] boolValue] && ![row[@"includeNonContacts"] boolValue],
			"the row reports the contact flags as the server set them");
	TGTestExpectTrue(&outcome, [row[@"includeGroups"] boolValue] && ![row[@"includeChannels"] boolValue],
			"the row reports the chat type flags as the server set them");

	NSDictionary *anonymous = TGChatFolderRow(folder, nil);
	TGTestExpectTrue(&outcome, anonymous[@"id"] == nil,
			"a folder read without an id has no id key, so it cannot be mistaken for a saved folder");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestFolderRowIsNilWithoutAFolder(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGChatFolderRow(nil, @1) == nil,
			"no folder must give no row, not an empty folder");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestInviteLinkRowCarriesLinkNameAndChats(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatFolderInviteLink *link = [TDChatFolderInviteLink objectWithJSON:@{@"@type" : @"chatFolderInviteLink",
		@"invite_link" : @"https://t.me/addlist/abc",
		@"name" : @"Friends",
		@"chat_ids" : @[ @11, @12 ]}];

	NSDictionary *row = TGChatFolderInviteLinkRow(link);

	TGTestExpectTrue(&outcome, [row[@"link"] isEqualToString:@"https://t.me/addlist/abc"],
			"the row carries the invite link");
	TGTestExpectTrue(&outcome, [row[@"name"] isEqualToString:@"Friends"],
			"the row carries the link's name");
	TGTestExpectEqualInteger(&outcome, [row[@"chatIds"] count], 2,
			"the row carries the chats the link adds");
	TGTestExpectTrue(&outcome, TGChatFolderInviteLinkRow(nil) == nil,
			"no link gives no row");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestInviteLinkInfoRowReadsFolderAndChatIds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatFolderInviteLinkInfo *info = [TDChatFolderInviteLinkInfo objectWithJSON:@{@"@type" : @"chatFolderInviteLinkInfo",
		@"chat_folder_info" : @{@"@type" : @"chatFolderInfo",
			@"id" : @9,
			@"name" : @{@"@type" : @"chatFolderName",
				@"text" : @{@"@type" : @"formattedText", @"text" : @"Friends", @"entities" : @[]}},
			@"icon" : @{@"@type" : @"chatFolderIcon", @"name" : @"Cat"},
			@"color_id" : @2,
			@"is_shareable" : @YES},
		@"missing_chat_ids" : @[ @3 ],
		@"added_chat_ids" : @[ @4, @5 ]}];

	NSDictionary *row = TGChatFolderInviteLinkInfoRow(info);

	TGTestExpectTrue(&outcome, [row[@"title"] isEqualToString:@"Friends"],
			"the preview carries the folder's name");
	TGTestExpectTrue(&outcome, [row[@"icon"] isEqualToString:@"Cat"],
			"the preview carries the folder's icon");
	TGTestExpectTrue(&outcome, [row[@"folderId"] isEqualToNumber:@9],
			"the preview carries the folder id, so joining can be matched to it");
	TGTestExpectEqualInteger(&outcome, [row[@"missingChatIds"] count], 1,
			"the preview lists the chats the folder cannot add");
	TGTestExpectEqualInteger(&outcome, [row[@"addedChatIds"] count], 2,
			"the preview lists the chats the folder would add");
	TGTestExpectTrue(&outcome, TGChatFolderInviteLinkInfoRow(nil) == nil,
			"no info gives no preview");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestDetailRowReadsDraftPinAndMute(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = [TDChat objectWithJSON:@{@"@type" : @"chat",
		@"id" : @7,
		@"title" : @"Chat",
		@"unread_count" : @4,
		@"is_marked_as_unread" : @NO,
		@"draft_message" : @{@"@type" : @"draftMessage",
			@"content" : @{@"@type" : @"draftMessageContentText",
				@"text" : @{@"@type" : @"formattedText", @"text" : @"half written", @"entities" : @[]}}},
		@"positions" : @[ @{@"@type" : @"chatPosition",
			@"list" : @{@"@type" : @"chatListMain"},
			@"order" : @"1",
			@"is_pinned" : @YES} ],
		@"notification_settings" : @{@"@type" : @"chatNotificationSettings", @"mute_for" : @60}}];

	NSDictionary *row = TGChatListDetailRow(chat);

	TGTestExpectTrue(&outcome, [row[@"draft"] isEqualToString:@"half written"],
			"the row carries the plain text of a text draft");
	TGTestExpectEqualInteger(&outcome, [row[@"unread"] integerValue], 4,
			"the row carries the unread count");
	TGTestExpectTrue(&outcome, [row[@"isPinned"] boolValue],
			"a chat pinned in the main list is pinned in the row");
	TGTestExpectTrue(&outcome, [row[@"isMuted"] boolValue],
			"a chat with a mute duration is muted in the row");
	TGTestExpectTrue(&outcome, [row[@"source"] isEqualToString:@""],
			"a chat with no special source has an empty source");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestDetailRowReadsPublicServiceAnnouncement(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = [TDChat objectWithJSON:@{@"@type" : @"chat",
		@"id" : @8,
		@"positions" : @[ @{@"@type" : @"chatPosition",
			@"list" : @{@"@type" : @"chatListArchive"},
			@"order" : @"2",
			@"is_pinned" : @YES,
			@"source" : @{@"@type" : @"chatSourcePublicServiceAnnouncement",
				@"type" : @"welcome",
				@"text" : @"Hello from the service"}} ]}];

	NSDictionary *row = TGChatListDetailRow(chat);

	TGTestExpectTrue(&outcome, ![row[@"isPinned"] boolValue],
			"a pin in the archive does not count as pinned in the main list");
	TGTestExpectTrue(&outcome, [row[@"source"] isEqualToString:@"psa"],
			"a public service announcement is marked as psa");
	TGTestExpectTrue(&outcome, [row[@"sourceText"] isEqualToString:@"Hello from the service"],
			"the announcement's text is carried in the row");
	TGTestExpectTrue(&outcome, TGChatListDetailRow(nil) == nil,
			"no chat gives no detail row");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestTheBadgeCountsWhatTheSettingsSay(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *chats = @[
		@{ @"unread" : @(3) },
		@{ @"unread" : @(7), @"isMuted" : @YES },
		@{ @"unread" : @(0), @"markedUnread" : @YES },
		@{ @"unread" : @(0) },
		@"not a chat at all",
	];

	TGTestExpectEqualInteger(&outcome, TGUnreadBadgeCountInChatRows(chats, YES, NO), 2,
			"counting chats without the muted ones: the one with three unread and the one marked "
			"unread by hand");
	TGTestExpectEqualInteger(&outcome, TGUnreadBadgeCountInChatRows(chats, YES, YES), 3,
			"including muted adds the muted chat, still as one chat");
	TGTestExpectEqualInteger(&outcome, TGUnreadBadgeCountInChatRows(chats, NO, NO), 4,
			"counting messages: three unread plus the one a hand-marked chat contributes");
	TGTestExpectEqualInteger(&outcome, TGUnreadBadgeCountInChatRows(chats, NO, YES), 11,
			"counting messages including muted adds that chat's seven");

	TGTestExpectEqualInteger(&outcome, TGUnreadBadgeCountInChatRows(@[], YES, YES), 0,
			"no chats, no badge");
	TGTestExpectEqualInteger(&outcome, TGUnreadBadgeCountInChatRows(nil, YES, YES), 0,
			"nothing to count is not a crash");

	return outcome;
}

TGTestOutcome TGFlattenChatListTestChatCountUpdateFeedsTheBadge(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *update = @{
		@"@type" : @"updateUnreadChatCount",
		@"total_count" : @40,
		@"unread_count" : @7,
		@"unread_unmuted_count" : @3,
		@"marked_as_unread_count" : @2,
		@"marked_as_unread_unmuted_count" : @1,
	};

	TGTestExpectEqualLongLong(&outcome, TGUnreadChatCountFromUpdate(update, YES), 9,
			"counting chats with muted ones included adds the chats marked unread by hand to "
			"the chats that have unread messages");
	TGTestExpectEqualLongLong(&outcome, TGUnreadChatCountFromUpdate(update, NO), 4,
			"and the unmuted pair does the same among unmuted chats");
	TGTestExpectEqualLongLong(&outcome, TGUnreadChatCountFromUpdate(@{}, YES), 0,
			"an update with no counts is zero rather than a stale number");
	TGTestExpectEqualLongLong(&outcome, TGUnreadChatCountFromUpdate(nil, NO), 0,
			"and so is no update at all");
	TGTestExpectEqualLongLong(&outcome,
			TGUnreadChatCountFromUpdate(@{@"unread_count" : @(-3),
				@"marked_as_unread_count" : @2}, YES), 2,
			"a negative count cannot subtract from the badge");

	return outcome;
}
