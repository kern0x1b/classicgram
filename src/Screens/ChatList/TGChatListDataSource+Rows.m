#import "TGChatListDataSource.h"
#import "TGChatListViewControllerInternal.h"
#import "TGChatListHelpers.h"
#import "TGChatPreviewKind.h"
#import "TGChatListRowData.h"
#import "TGChatTitleCredibility.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatState.h"
#import "TGClient+SecretChats.h"
#import "TGSingleLinePreview.h"
#import "TGStringTruncation.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static void TGChatListApplyPreview(TGChatListRowData *data, NSDictionary *chat, TGChatListViewController *controller, BOOL plain) {
	NSDictionary *detail = [chat[@"id"] isKindOfClass:[NSNumber class]]
		? TGReplyDictionary(controller.rowDetails[chat[@"id"]])
		: nil;
	NSString *action = TGReplyString(chat[@"action"]);
	NSString *draft = TGReplyString(chat[@"draft"]);
	NSString *handshake = [controller secretHandshakeTextForChat:chat];
	TGChatPreviewKind previewKind = TGChatPreviewKindForRow(action.length > 0,
		handshake.length > 0,
		draft.length > 0,
		[TGReplyString(detail[@"source"]) isEqualToString:@"psa"],
		controller.searchResults != nil);
	if (previewKind == TGChatPreviewKindAction) {
		data.previewText = TGSingleLinePreviewText(action);
		data.previewAccented = plain;
		data.previewTyping = !plain;
	} else if (previewKind == TGChatPreviewKindHandshake) {
		data.previewText = TGSingleLinePreviewText(handshake);
		data.previewAccented = plain;
		data.previewTyping = !plain;
	} else if (previewKind == TGChatPreviewKindDraft) {
		data.draft = YES;
		data.previewText = TGSingleLinePreviewText(draft);
	} else if (previewKind == TGChatPreviewKindAnnouncement) {
		NSString *note = TGReplyString(detail[@"sourceText"]);
		data.authorText = note.length ? note : TGStr_ChatList_PublicServiceAnnouncement();
		data.previewText = TGSingleLinePreviewText(TGReplyString(chat[@"text"]) ?: @"");
	} else {
		NSString *preview = TGReplyString(chat[@"text"]) ?: @"";
		NSRange split = [chat[@"isGroup"] boolValue] && !controller.searchResults
			? [preview rangeOfString:@": "]
			: NSMakeRange(NSNotFound, 0);
		if (split.location != NSNotFound && split.location > 0 && split.location <= 40) {
			data.authorText = [preview substringToIndex:split.location];
			preview = [preview substringFromIndex:split.location + split.length];
		}
		data.previewText = TGSingleLinePreviewText(preview);
	}
}

@implementation TGChatListDataSource (Rows)

- (TGChatListRowData *)dataForHeaderKind:(NSString *)kind plain:(BOOL)plain {
	TGChatListViewController *controller = self.controller;
	BOOL archive = [kind isEqualToString:@"archive"];
	TGChatListRowData *data = [[TGChatListRowData alloc] init];
	data.controller = controller;
	data.headerKind = kind;
	data.title = archive ? TGStr_ChatList_ArchivedChatsTitle() : TGSavedMessagesTitle();
	NSDictionary *topArchivedChat = archive ? TGReplyArray([TGClient shared].archivedChats).firstObject : nil;
	if (topArchivedChat)
		TGChatListApplyPreview(data, topArchivedChat, controller, plain);
	else
		data.previewText = archive ? @"" : TGStr_ChatList_SavedMessagesSubtitle();
	data.avatar = archive
		? [TGIcons archiveAvatarOfSide:kAvatar]
		: [TGIcons savedMessagesAvatarOfSide:kAvatar];
	return data;
}

- (TGChatListRowData *)dataForChat:(NSDictionary *)chat search:(BOOL)search {
	TGChatListViewController *controller = self.controller;
	TGClient *client = [TGClient shared];
	int64_t chatId = [chat[@"id"] longLongValue];

	TGChatListRowData *data = [[TGChatListRowData alloc] init];
	data.controller = controller;
	data.chatId = chatId;
	data.chat = chat;
	data.title = TGReplyString(chat[@"title"]) ?: @"";
	data.secretTitle = !search && chatId && [client secretChatIdForChat:chatId] != 0;

	NSString *marker = nil;
	BOOL bold = NO;
	data.dateText = TGChatDateParts([chat[@"date"] doubleValue], &marker, &bold);
	data.dateSuffix = marker;
	data.dateBold = bold;

	TGChatListApplyPreview(data, chat, controller, NO);

	data.unread = [chat[@"unread"] integerValue];
	data.markedUnread = data.unread <= 0 && [controller chatIsUnread:chat];
	data.mention = [chat[@"unreadMentionCount"] integerValue] > 0;
	data.reaction = [chat[@"unreadReactionCount"] integerValue] > 0;
	data.pinned = [chat[@"isPinned"] boolValue];
	data.online = [chat[@"isOnline"] boolValue] && ![chat[@"isSaved"] boolValue];
	data.outgoing = [chat[@"outgoing"] boolValue];
	data.outgoingRead = [chat[@"outgoingRead"] boolValue];
	data.pending = [chat[@"sendPending"] boolValue];
	data.failed = [chat[@"sendFailed"] boolValue];
	data.muted = [chat[@"isMuted"] boolValue];
	data.group = [chat[@"isGroup"] boolValue];

	data.premium = [client cachedPremiumForChatId:chatId];
	TGPeerBadges *credibility = [client cachedCredibilityForChatId:chatId];
	data.credibilityText = TGChatTitleCredibilityMark(credibility);
	data.credibilityWarning = TGChatTitleCredibilityMarkIsWarning(credibility);
	NSDictionary *tag = [client primaryFolderTagForChatId:chatId];
	if (tag) {
		data.folderTagText = [(tag[@"title"] ?: @"") uppercaseString];
		data.folderTagColour = [TGTheme folderTagColourForColourId:[tag[@"colorId"] integerValue]];
	}

	NSString *avatarKey = TGAvatarKeyForChat(chat);
	UIImage *photo = avatarKey.length ? controller.avatars[avatarKey] : nil;
	if ([chat[@"isSaved"] boolValue])
		photo = [TGIcons savedMessagesAvatarOfSide:kAvatar];
	if (!photo)
		photo = [controller blurredAvatarPlaceholderForChat:chat];
	if (!photo) {
		NSString *initials = data.title.length ? TGSafeFirstCharacter(data.title) : @"?";
		photo = [TGIcons avatarWithInitials:initials.uppercaseString size:kAvatar colourId:chatId];
	}
	data.avatar = photo;

	data.multiSelecting = controller.multiSelecting;
	data.selected = [controller.selectedChatIds containsObject:@(chatId)];
	data.swipeActions = [controller swipeActionsForChat:chat];
	return data;
}

@end
