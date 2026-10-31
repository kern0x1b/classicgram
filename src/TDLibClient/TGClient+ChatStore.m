#import "TDLib.h"
#import "TGClient+ChatStore.h"
#import "TGClient+Private.h"
#import "TGClient+ChatState.h"
#import "TGClient+UserStatus.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TDSenders.h"
#import "TGChatDerivation.h"
#import "TGChatListOutgoingState.h"
#import "TGChatListPreviewAuthor.h"
#import "TGMessagePreview.h"
#import "TGNotificationCatalog.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGUpdateRoutes.h"

static NSArray<TDChatPosition *> *TGChatStoreReplacingPosition(NSArray<TDChatPosition *> *positions,
	TDChatPosition *position) {
	NSMutableArray<TDChatPosition *> *out = [NSMutableArray array];
	for (TDChatPosition *existing in positions) {
		if (existing.list.kind != position.list.kind)
			[out addObject:existing];
	}
	[out addObject:position];
	return out;
}

static BOOL TGChatStoreIsListPosition(TDChatPosition *position) {
	return position.list.kind == TDChatListKindChatListMain ||
		position.list.kind == TDChatListKindChatListArchive;
}

static void TGChatStorePostChangeNotification(TDUpdateKind kind, int64_t chatId) {
	switch (kind) {
		case TDUpdateKindUpdateChatReadOutbox:
			[TGChatReadOutboxDidChange postObject:@(chatId) chatId:chatId];
			break;
		case TDUpdateKindUpdateChatDraftMessage:
			[TGChatDraftDidChange postObject:@(chatId) chatId:chatId];
			break;
		case TDUpdateKindUpdateChatVideoChat:
			[TGChatVideoChatDidChange postObject:@(chatId) chatId:chatId];
			break;
		case TDUpdateKindUpdateChatEmojiStatus:
			[TGChatEmojiStatusDidChange postObject:@(chatId) chatId:chatId];
			break;
		case TDUpdateKindUpdateChatNotificationSettings:
			[TGChatNotificationSettingsDidChange postObject:@(chatId) chatId:chatId];
			break;
		case TDUpdateKindUpdateChatIsTranslatable:
			[TGChatIsTranslatableDidChange postObject:@(chatId) chatId:chatId];
			break;
		default:
			break;
	}
}

@implementation TGClient (ChatStore)

- (TDChat *)chatForId:(int64_t)chatId {
	return self.chatsById[@(chatId)];
}

- (TDSupergroup *)supergroupForChat:(TDChat *)chat {
	int64_t supergroupId = TGChatSupergroupId(chat);
	return supergroupId ? self.supergroupsById[@(supergroupId)] : nil;
}

- (BOOL)isForumChat:(TDChat *)chat {
	return [self supergroupForChat:chat].isForum;
}

- (BOOL)isAdministeredDirectMessagesChat:(TDChat *)chat {
	return [self supergroupForChat:chat].isAdministeredDirectMessagesGroup;
}

- (void)storeSupergroup:(TDSupergroup *)group {
	if (!group.identifier)
		return;
	[self capSupergroupFlagRegistriesIfNeeded];
	self.supergroupsById[@(group.identifier)] = group;
	[self rebuildChats];
}

- (void)mergeChat:(TDChat *)chat {
	if (!chat.identifier)
		return;
	NSNumber *chatId = @(chat.identifier);
	[self tgSecretRemember:chat.rawJSON];

	if (!self.chatsConfirmedByServer)
		self.chatsConfirmedByServer = [NSMutableSet set];
	[self.chatsConfirmedByServer addObject:chatId];

	TDChat *previous = self.chatsById[chatId];
	self.chatsById[chatId] = chat;
	if (!previous || previous.lastReadOutboxMessageId != chat.lastReadOutboxMessageId)
		[TGChatReadOutboxDidChange postObject:chatId chatId:chat.identifier];

	[self mergeForumFlagForChat:chat];
	[self rebuildChats];
}

- (void)mergeForumFlagForChat:(TDChat *)chat {
	int64_t supergroupId = TGChatSupergroupId(chat);
	if (!supergroupId || self.supergroupsById[@(supergroupId)])
		return;

	__weak typeof(self) weakSelf = self;
	[self tdGetSupergroupWithSupergroupId:supergroupId completion:^(TDSupergroup *group, TDError *error) {
		TGClient *strongSelf = weakSelf;
		if (strongSelf && group)
			[strongSelf storeSupergroup:group];
	}];
}

- (void)replaceChatId:(int64_t)chatId with:(TDChat * (^)(TDChat *chat))change {
	TDChat *chat = self.chatsById[@(chatId)];
	if (chat)
		self.chatsById[@(chatId)] = change(chat);
}

- (void)applyChatUpdate:(TDUpdate *)typed {
	int64_t chatIdValue = TGChatIdOfChatUpdate(typed);
	if (!chatIdValue)
		return;
	NSNumber *chatId = @(chatIdValue);

	if (!self.chatsConfirmedByServer)
		self.chatsConfirmedByServer = [NSMutableSet set];
	[self.chatsConfirmedByServer addObject:chatId];

	TDChat *chat = self.chatsById[chatId];
	if (typed.kind == TDUpdateKindUpdateChatPosition) {
		TDUpdateChatPosition *u = (TDUpdateChatPosition *)typed;
		if (!TGChatStoreIsListPosition(u.position))
			return;
		if (chat)
			self.chatsById[chatId] = [chat withPositions:TGChatStoreReplacingPosition(chat.positions, u.position)];
	} else {
		TDChat *changed = chat ? [TDChatRepository applyUpdate:typed toChat:chat] : nil;
		if (changed)
			self.chatsById[chatId] = changed;
		TGChatStorePostChangeNotification(typed.kind, chatIdValue);
	}
	[self rebuildChats];
}

- (NSString *)previewTextForChat:(TDChat *)chat {
	TDMessage *last = chat.lastMessage;
	NSString *text = TGMessagePreview(last, TGCurrentFlattenContext());
	BOOL isGroup = TGChatIsGroup(chat);
	BOOL isChannelPost = last.isChannelPost;
	if (!isGroup || isChannelPost)
		return text;

	if (last.isOutgoing)
		return TGChatListPreviewWithAuthor(text, isGroup, YES, isChannelPost, nil,
			TGStr_DialogList_You());

	TDMessageSender *sender = last.senderId;
	int64_t senderUserId = sender.kind == TDMessageSenderKindMessageSenderUser
		? ((TDMessageSenderUser *)sender).userId
		: 0;
	if (!senderUserId) {
		int64_t senderChatId = sender.kind == TDMessageSenderKindMessageSenderChat
			? ((TDMessageSenderChat *)sender).chatId
			: 0;
		TDChat *senderChat = senderChatId ? [self chatForId:senderChatId] : nil;
		NSString *chatTitle = senderChat ? TGChatTitle(senderChat, [self savedMessagesChatId]) : nil;
		return TGChatListPreviewWithAuthor(text, isGroup, NO, isChannelPost, chatTitle, nil);
	}

	NSString *who = [self nameForUserId:senderUserId];
	if (!who.length) {
		[self ensureUserNameForChatList:senderUserId];
		if ([self.userNameLookupStates[@(senderUserId)] integerValue] != TGUserNameLookupUnresolved)
			return text;
		who = TGStr_Contacts_UnknownName();
	}
	return TGChatListPreviewWithAuthor(text, isGroup, NO, isChannelPost, who, nil);
}

- (NSString *)chatActionPhraseForChatId:(int64_t)chatId {
	return self.chatActionsByChatId[@(chatId)][@"action"] ?: @"";
}

- (BOOL)isOnlineChat:(TDChat *)chat {
	return TGChatIsPrivate(chat) && [self cachedPresenceForUserId:chat.identifier].isOnline;
}

- (void)rebuildChats {
	NSMutableArray<TDChat *> *main = [NSMutableArray array];
	NSMutableArray<TDChat *> *archived = [NSMutableArray array];
	for (TDChat *chat in self.chatsById.allValues) {
		if (TGChatArchiveListOrder(chat) > 0)
			[archived addObject:chat];
		else if (TGChatMainListOrder(chat) > 0)
			[main addObject:chat];
	}
	[main sortUsingComparator:^NSComparisonResult(TDChat *a, TDChat *b) {
		int64_t oa = TGChatMainListOrder(a);
		int64_t ob = TGChatMainListOrder(b);
		return oa == ob ? NSOrderedSame : (oa > ob ? NSOrderedAscending : NSOrderedDescending);
	}];
	[archived sortUsingComparator:^NSComparisonResult(TDChat *a, TDChat *b) {
		int64_t oa = TGChatArchiveListOrder(a);
		int64_t ob = TGChatArchiveListOrder(b);
		return oa == ob ? NSOrderedSame : (oa > ob ? NSOrderedAscending : NSOrderedDescending);
	}];

	self.chats = main;
	self.archivedChats = archived;

	[self scheduleChatsChanged];
}

- (void)scheduleChatsChanged {
	if (self.chatsNotifyScheduled)
		return;
	self.chatsNotifyScheduled = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.chatsNotifyScheduled = NO;
		if ([UIApplication sharedApplication].applicationState != UIApplicationStateActive) {
			strongSelf.chatsChangedWhileBackgrounded = YES;
			[strongSelf saveCachedChatsThrottled];
			return;
		}
		strongSelf.chatsChangedWhileBackgrounded = NO;
		[strongSelf postChatsAndArchiveChanged];
		[strongSelf saveCachedChatsThrottled];
	});
}

@end
