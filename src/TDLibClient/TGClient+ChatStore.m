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
#import "TGFlattenMessage.h"
#import "TGLocalization.h"
#import "TGStrings.h"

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
		[[NSNotificationCenter defaultCenter]
			postNotificationName:TGChatReadOutboxDidChangeNotification
						  object:chatId];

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

- (void)applyChatUpdate:(NSDictionary *)update {
	NSNumber *chatId = update[@"chat_id"];
	if (!chatId)
		return;

	if (!self.chatsConfirmedByServer)
		self.chatsConfirmedByServer = [NSMutableSet set];
	[self.chatsConfirmedByServer addObject:chatId];

	TDUpdate *typed = [TDUpdate objectWithJSON:update];
	NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
	BOOL changed = YES;
	switch (typed.kind) {
		case TDUpdateKindUpdateChatTitle: {
			TDUpdateChatTitle *u = (TDUpdateChatTitle *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) { return [c withTitle:u.title]; }];
			break;
		}
		case TDUpdateKindUpdateChatPhoto: {
			TDUpdateChatPhoto *u = (TDUpdateChatPhoto *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) { return [c withPhoto:u.photo]; }];
			break;
		}
		case TDUpdateKindUpdateChatLastMessage: {
			TDUpdateChatLastMessage *u = (TDUpdateChatLastMessage *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) {
				TDChat *next = [c withLastMessage:u.lastMessage];
				return u.positions.count ? [next withPositions:u.positions] : next;
			}];
			break;
		}
		case TDUpdateKindUpdateChatPosition: {
			TDUpdateChatPosition *u = (TDUpdateChatPosition *)typed;
			if (!TGChatStoreIsListPosition(u.position)) {
				changed = NO;
				break;
			}
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) {
				return [c withPositions:TGChatStoreReplacingPosition(c.positions, u.position)];
			}];
			break;
		}
		case TDUpdateKindUpdateChatReadInbox: {
			TDUpdateChatReadInbox *u = (TDUpdateChatReadInbox *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) {
				return [[c withLastReadInboxMessageId:u.lastReadInboxMessageId] withUnreadCount:u.unreadCount];
			}];
			break;
		}
		case TDUpdateKindUpdateChatReadOutbox: {
			TDUpdateChatReadOutbox *u = (TDUpdateChatReadOutbox *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) {
				return [c withLastReadOutboxMessageId:u.lastReadOutboxMessageId];
			}];
			[center postNotificationName:TGChatReadOutboxDidChangeNotification object:chatId];
			break;
		}
		case TDUpdateKindUpdateChatDraftMessage: {
			TDUpdateChatDraftMessage *u = (TDUpdateChatDraftMessage *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) {
				TDChat *next = [c withDraftMessage:u.draftMessage];
				return u.positions.count ? [next withPositions:u.positions] : next;
			}];
			[center postNotificationName:TGChatDraftDidChangeNotification object:chatId];
			break;
		}
		case TDUpdateKindUpdateChatVideoChat: {
			TDUpdateChatVideoChat *u = (TDUpdateChatVideoChat *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) { return [c withVideoChat:u.videoChat]; }];
			[center postNotificationName:TGChatVideoChatDidChangeNotification object:chatId];
			break;
		}
		case TDUpdateKindUpdateChatEmojiStatus: {
			TDUpdateChatEmojiStatus *u = (TDUpdateChatEmojiStatus *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) { return [c withEmojiStatus:u.emojiStatus]; }];
			[center postNotificationName:TGChatEmojiStatusDidChangeNotification object:chatId];
			break;
		}
		case TDUpdateKindUpdateChatNotificationSettings: {
			TDUpdateChatNotificationSettings *u = (TDUpdateChatNotificationSettings *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) {
				return [c withNotificationSettings:u.notificationSettings];
			}];
			[center postNotificationName:TGChatNotificationSettingsDidChangeNotification object:chatId];
			break;
		}
		case TDUpdateKindUpdateChatIsMarkedAsUnread: {
			TDUpdateChatIsMarkedAsUnread *u = (TDUpdateChatIsMarkedAsUnread *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) { return [c withIsMarkedAsUnread:u.isMarkedAsUnread]; }];
			break;
		}
		case TDUpdateKindUpdateChatIsTranslatable: {
			TDUpdateChatIsTranslatable *u = (TDUpdateChatIsTranslatable *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) { return [c withIsTranslatable:u.isTranslatable]; }];
			[center postNotificationName:TGChatIsTranslatableDidChangeNotification object:chatId];
			break;
		}
		case TDUpdateKindUpdateChatUnreadMentionCount: {
			TDUpdateChatUnreadMentionCount *u = (TDUpdateChatUnreadMentionCount *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) { return [c withUnreadMentionCount:u.unreadMentionCount]; }];
			break;
		}
		case TDUpdateKindUpdateChatUnreadReactionCount: {
			TDUpdateChatUnreadReactionCount *u = (TDUpdateChatUnreadReactionCount *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) { return [c withUnreadReactionCount:u.unreadReactionCount]; }];
			break;
		}
		case TDUpdateKindUpdateChatMessageAutoDeleteTime: {
			TDUpdateChatMessageAutoDeleteTime *u = (TDUpdateChatMessageAutoDeleteTime *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) {
				return [c withMessageAutoDeleteTime:u.messageAutoDeleteTime];
			}];
			break;
		}
		case TDUpdateKindUpdateChatPermissions: {
			TDUpdateChatPermissions *u = (TDUpdateChatPermissions *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) { return [c withPermissions:u.permissions]; }];
			break;
		}
		case TDUpdateKindUpdateChatHasProtectedContent: {
			TDUpdateChatHasProtectedContent *u = (TDUpdateChatHasProtectedContent *)typed;
			[self replaceChatId:u.chatId with:^TDChat *(TDChat *c) {
				return [c withHasProtectedContent:u.hasProtectedContent];
			}];
			break;
		}
		default:
			changed = NO;
			break;
	}
	if (changed)
		[self rebuildChats];
}

- (NSString *)previewTextForChat:(TDChat *)chat {
	TDMessage *last = chat.lastMessage;
	NSString *text = TGMessagePreview(last.rawJSON, TGCurrentFlattenContext());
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
		__weak typeof(self) weakSelf = self;
		[self ensureUserName:senderUserId completion:^{ [weakSelf rebuildChats]; }];
		return text;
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
