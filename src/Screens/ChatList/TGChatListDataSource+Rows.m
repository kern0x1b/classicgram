#import "TGChatListDataSource.h"
#import "TDLib.h"
#import "TGChatListViewControllerInternal.h"
#import "TGChatListHelpers.h"
#import "TGChatPreviewKind.h"
#import "TGChatListRowData.h"
#import "TGChatListOutgoingState.h"
#import "TGChatTitleCredibility.h"
#import "TGChatDerivation.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatState.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatStore.h"
#import "TGClient+SecretChats.h"
#import "TGSingleLinePreview.h"
#import "TGStringTruncation.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGChatService.h"
#import "TGMessageService.h"
#import "TGSettingsService.h"
#import "TGContactsService.h"
#import "TGFolderService.h"

static NSString *TGChatListPreviewText(TDChat *chat) {
	return chat.lastMessage ? ([TGMessageService previewTextForChat:chat]) : nil;
}

static void TGChatListApplyPreview(TGChatListRowData *data, TDChat *chat, TGChatListViewController *controller, BOOL plain) {
	NSString *action = [TGChatService chatActionPhraseForChatId:chat.identifier];
	NSString *draft = TGChatDraftText(chat);
	NSString *handshake = [controller secretHandshakeTextForChat:chat];
	TGChatPreviewKind previewKind = TGChatPreviewKindForRow(action.length > 0,
		handshake.length > 0,
		draft.length > 0,
		TGChatIsPublicServiceAnnouncement(chat),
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
		NSString *note = TGChatPublicServiceAnnouncementText(chat);
		data.authorText = note.length ? note : TGStr_ChatList_PublicServiceAnnouncement();
		data.previewText = TGSingleLinePreviewText(TGChatListPreviewText(chat));
	} else {
		NSString *preview = TGChatListPreviewText(chat);
		NSRange split = TGChatIsGroup(chat) && !controller.searchResults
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
	TDChat *topArchivedChat = archive ? [TGSettingsService archivedChats].firstObject : nil;
	if (topArchivedChat)
		TGChatListApplyPreview(data, topArchivedChat, controller, plain);
	else
		data.previewText = archive ? @"" : TGStr_ChatList_SavedMessagesSubtitle();
	data.avatar = archive
		? [TGIcons archiveAvatarOfSide:kAvatar]
		: [TGIcons savedMessagesAvatarOfSide:kAvatar];
	return data;
}

- (TGChatListRowData *)dataForChat:(TDChat *)chat search:(BOOL)search {
	TGChatListViewController *controller = self.controller;
	int64_t chatId = chat.identifier;
	int64_t savedId = [TGSettingsService savedMessagesChatId];
	BOOL isSaved = TGChatIsSavedMessages(chat, savedId);
	TDMessage *last = chat.lastMessage;

	TGChatListRowData *data = [[TGChatListRowData alloc] init];
	data.controller = controller;
	data.chatId = chatId;
	data.chat = chat;
	data.title = TGChatTitle(chat, savedId);
	data.secretTitle = !search && chatId && [TGContactsService secretChatIdForChat:chatId] != 0;

	NSString *marker = nil;
	BOOL bold = NO;
	data.dateText = TGChatDateParts((double)last.date, &marker, &bold);
	data.dateSuffix = marker;
	data.dateBold = bold;

	TGChatListApplyPreview(data, chat, controller, NO);

	data.unread = chat.unreadCount;
	data.markedUnread = data.unread <= 0 && [controller chatIsUnread:chat];
	data.mention = chat.unreadMentionCount > 0;
	data.reaction = chat.unreadReactionCount > 0;
	data.pinned = TGChatIsPinnedInMain(chat);
	data.online = [TGChatService isOnlineChat:chat] && !isSaved;
	BOOL hasReader = !isSaved && !TGChatIsChannel(chat);
	NSDictionary *state = TGChatListOutgoingState(last, hasReader);
	data.outgoing = [state[@"outgoing"] boolValue];
	data.pending = [state[@"pending"] boolValue];
	data.failed = [state[@"failed"] boolValue];
	int64_t lastId = last.identifier;
	data.outgoingRead = lastId != 0 && chat.lastReadOutboxMessageId >= lastId;
	data.muted = [TGChatService effectiveMutedForChat:chat];
	data.group = TGChatIsGroup(chat);

	data.premium = [TGChatService cachedPremiumForChatId:chatId];
	TGPeerBadges *credibility = [TGChatService cachedCredibilityForChatId:chatId];
	data.credibilityText = TGChatTitleCredibilityMark(credibility);
	data.credibilityWarning = TGChatTitleCredibilityMarkIsWarning(credibility);
	NSDictionary *tag = [TGFolderService primaryFolderTagForChatId:chatId];
	if (tag) {
		data.folderTagText = [(tag[@"title"]) uppercaseString];
		data.folderTagColour = [TGTheme folderTagColourForColourId:[tag[@"colorId"] integerValue]];
	}

	NSString *avatarKey = TGAvatarKeyForChat(chat);
	UIImage *photo = avatarKey.length ? controller.avatars[avatarKey] : nil;
	if (isSaved)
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
