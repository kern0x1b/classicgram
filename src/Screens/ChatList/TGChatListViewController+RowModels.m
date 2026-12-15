#import "TGChatListViewController+RowModels.h"
#import "TGChatActionService.h"
#import "TGChatListRowModel.h"
#import "TGChatListRowData.h"
#import "TGChatListListBridge.h"
#import "TGChatListModels.h"
#import "TGChatListHelpers.h"
#import "TGChatPreviewKind.h"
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
#import "TDLib.h"

static NSString *TGChatListPreviewText(TDChat *chat) {
	return chat.lastMessage ? [TGMessageService previewTextForChat:chat] : nil;
}

static void TGChatListApplyPreview(TGChatListRowData *data, TDChat *chat, TGChatListViewController *controller, BOOL plain) {
	NSString *action = [TGChatActionService chatActionPhraseForChatId:chat.identifier];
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

@implementation TGChatListViewController (RowModels)

- (TGChatListRowData *)dataForHeaderKind:(NSString *)kind plain:(BOOL)plain {
	BOOL archive = [kind isEqualToString:@"archive"];
	TGChatListRowData *data = [[TGChatListRowData alloc] init];
	data.controller = self;
	data.headerKind = kind;
	data.title = archive ? TGStr_ChatList_ArchivedChatsTitle() : TGSavedMessagesTitle();
	TDChat *topArchivedChat = archive ? [TGSettingsService archivedChats].firstObject : nil;
	if (topArchivedChat)
		TGChatListApplyPreview(data, topArchivedChat, self, plain);
	else
		data.previewText = archive ? @"" : TGStr_ChatList_SavedMessagesSubtitle();
	data.avatar = archive
		? [TGIcons archiveAvatarOfSide:kAvatar]
		: [TGIcons savedMessagesAvatarOfSide:kAvatar];
	return data;
}

- (TGChatListRowData *)dataForChat:(TDChat *)chat search:(BOOL)search {
	int64_t chatId = chat.identifier;
	int64_t savedId = [TGSettingsService savedMessagesChatId];
	BOOL isSaved = TGChatIsSavedMessages(chat, savedId);
	TDMessage *last = chat.lastMessage;

	TGChatListRowData *data = [[TGChatListRowData alloc] init];
	data.controller = self;
	data.chatId = chatId;
	data.chat = chat;
	data.title = TGChatTitle(chat, savedId);
	data.secretTitle = !search && chatId && [TGContactsService secretChatIdForChat:chatId] != 0;

	NSString *marker = nil;
	BOOL bold = NO;
	data.dateText = TGChatDateParts((double)last.date, &marker, &bold);
	data.dateSuffix = marker;
	data.dateBold = bold;

	TGChatListApplyPreview(data, chat, self, NO);

	data.unread = chat.unreadCount;
	data.markedUnread = data.unread <= 0 && [self chatIsUnread:chat];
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
	UIImage *photo = avatarKey.length ? self.avatarCache.images[avatarKey] : nil;
	if (isSaved)
		photo = [TGIcons savedMessagesAvatarOfSide:kAvatar];
	if (!photo)
		photo = [self blurredAvatarPlaceholderForChat:chat];
	if (!photo) {
		NSString *initials = data.title.length ? TGSafeFirstCharacter(data.title) : @"?";
		photo = [TGIcons avatarWithInitials:initials.uppercaseString size:kAvatar colourId:chatId];
	}
	data.avatar = photo;

	data.multiSelecting = self.multiSelecting;
	data.selected = [self.selectedChatIds containsObject:@(chatId)];
	data.swipeKinds = [self swipeKindsForChat:chat];
	return data;
}

- (TGChatListRowModel *)modelWithIdentifier:(NSString *)identifier data:(TGChatListRowData *)data {
	TGChatListRowModel *model = [[TGChatListRowModel alloc] init];
	model.identifier = identifier;
	model.data = data;
	model.chat = data.chat;
	model.headerKind = data.headerKind;
	model.removeTitle = TGChatIsGroup(data.chat) ? TGStr_PeerInfo_AlertLeaveAction() : TGStr_Common_Delete();
	model.canRemove = self.tableView.editing && !self.searchResults && data.chat != nil;
	return model;
}

- (NSArray *)rowModels {
	NSMutableArray *models = [NSMutableArray array];
	if (self.searchResults) {
		for (TDChat *chat in self.searchResults) {
			TGChatListRowModel *model = [self modelWithIdentifier:[NSString stringWithFormat:@"chat.%lld", chat.identifier]
				data:[self dataForChat:chat search:YES]];
			model.isSearch = YES;
			[models addObject:model];
		}
		return models;
	}

	NSArray *headers = [self headerRows];
	for (NSString *kind in headers) {
		TGChatListRowModel *model = [self modelWithIdentifier:[@"header." stringByAppendingString:kind]
			data:[self dataForHeaderKind:kind plain:YES]];
		model.isHeader = YES;
		[models addObject:model];
	}

	NSArray *chats = [self visibleChats];
	NSInteger pinned = 0;
	while (pinned < (NSInteger)chats.count && TGChatIsPinnedInMain(chats[pinned]))
		pinned++;
	NSInteger limit = self.firstScreenRowLimit > 0 ? self.firstScreenRowLimit : (NSInteger)chats.count;
	for (NSInteger index = 0; index < MIN(pinned, limit); index++) {
		TDChat *chat = chats[(NSUInteger)index];
		TGChatListRowModel *model = [self modelWithIdentifier:[NSString stringWithFormat:@"chat.%lld", chat.identifier]
			data:[self dataForChat:chat search:NO]];
		model.isPinned = YES;
		[models addObject:model];
	}
	for (NSInteger index = pinned; index < MIN((NSInteger)chats.count, limit); index++) {
		TDChat *chat = chats[(NSUInteger)index];
		TGChatListRowModel *model = [self modelWithIdentifier:[NSString stringWithFormat:@"chat.%lld", chat.identifier]
			data:[self dataForChat:chat search:NO]];
		model.isChat = YES;
		[models addObject:model];
	}
	return models;
}

- (void)loadModelsWithCompletion:(void (^)(TGChatListModels *container, NSError *error))completion {
	TGChatListModels *container = [[TGChatListModels alloc] init];
	container.models = [self rowModels];
	completion(container, nil);
}

- (void)selectModel:(TGChatListRowModel *)model {
	if (model.isHeader)
		[self headerRowTapped:model.headerKind];
	else if (model.chat)
		[self chatRowTapped:model.chat];
}

- (void)removeModel:(TGChatListRowModel *)model {
	[self anchorSheetToRowWithIdentifier:[@"pinned_" stringByAppendingString:model.identifier]];
	if (model.chat)
		[self confirmDeleteChat:model.chat];
}

- (NSString *)screenTitle {
	return [self defaultTitle];
}

- (BOOL)hasHeaders {
	return [self headerRows].count > 0;
}

- (BOOL)hasPinned {
	NSArray *chats = [self visibleChats];
	NSInteger pinned = 0;
	while (pinned < (NSInteger)chats.count && TGChatIsPinnedInMain(chats[pinned]))
		pinned++;
	return pinned > 0 && !(pinned >= 2 && chats.count == self.chats.count);
}

- (BOOL)canReorderPinned {
	NSArray *chats = [self visibleChats];
	NSInteger pinned = 0;
	while (pinned < (NSInteger)chats.count && TGChatIsPinnedInMain(chats[pinned]))
		pinned++;
	return pinned >= 2 && chats.count == self.chats.count;
}

- (BOOL)hasChats {
	NSArray *chats = [self visibleChats];
	NSInteger pinned = 0;
	while (pinned < (NSInteger)chats.count && TGChatIsPinnedInMain(chats[pinned]))
		pinned++;
	return (NSInteger)chats.count > pinned;
}

- (BOOL)hasSearch {
	return self.searchResults != nil;
}

- (void)movePinned:(NSInteger)from to:(NSInteger)to {
	[self reorderPinnedChatFrom:from to:to];
}

@end
