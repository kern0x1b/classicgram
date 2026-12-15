#import "TGChatActionService.h"
#import "TGClient.h"
#import "TGClient+ChatStore.h"
#import "TGClient+ChatState.h"
#import "TGClient+ChatList.h"
#import "TGChatActionPhraseComposer.h"
#import "TGChatDerivation.h"
#import "TGNotificationCatalog.h"
#import "TGStrings.h"
#import "TGLocalization.h"
#import "TDLib.h"

static NSMutableDictionary<NSNumber *, NSMutableDictionary *> *TGChatActionsByChatId = nil;
static NSMutableDictionary *TGChatActionTimers = nil;
static id TGChatActionUpdateObserver = nil;
static id TGChatActionsResetObserver = nil;

@implementation TGChatActionService

+ (void)initialize {
	if (self != TGChatActionService.class)
		return;
	TGChatActionsByChatId = [NSMutableDictionary dictionary];
	TGChatActionTimers = [NSMutableDictionary dictionary];
	TGChatActionUpdateObserver = [TGChatActionUpdate observe:^(TGChatActionUpdatePayload *payload) {
		[self handleUpdateChatAction:payload.update];
	}];
	TGChatActionsResetObserver = [TGChatActionsReset observe:^{
		[self invalidateAllChatActionTimers];
		[TGChatActionsByChatId removeAllObjects];
	}];
}

+ (NSString *)chatActionPhraseForChatId:(int64_t)chatId {
	return TGChatActionsByChatId[@(chatId)][@"action"] ?: @"";
}

static void TGPostChatAction(TGClient *client, int64_t chatId, int64_t topicId, NSString *action) {
	[TGChatActionDidChange postObject:client chatId:chatId topicId:topicId text:action];
}

static int64_t TGChatActionSenderId(TDMessageSender *sender) {
	if (sender.kind == TDMessageSenderKindMessageSenderUser)
		return ((TDMessageSenderUser *)sender).userId;
	if (sender.kind == TDMessageSenderKindMessageSenderChat)
		return ((TDMessageSenderChat *)sender).chatId;
	return 0;
}

static BOOL TGChatActionSenderIsChat(TDMessageSender *sender) {
	return sender.kind == TDMessageSenderKindMessageSenderChat;
}

static int64_t TGChatActionTopicId(TDMessageTopic *topic) {
	if (topic.kind == TDMessageTopicKindMessageTopicForum)
		return ((TDMessageTopicForum *)topic).forumTopicId;
	if (topic.kind == TDMessageTopicKindMessageTopicThread)
		return ((TDMessageTopicThread *)topic).messageThreadId;
	if (topic.kind == TDMessageTopicKindMessageTopicDirectMessages)
		return ((TDMessageTopicDirectMessages *)topic).directMessagesChatTopicId;
	if (topic.kind == TDMessageTopicKindMessageTopicSavedMessages)
		return ((TDMessageTopicSavedMessages *)topic).savedMessagesTopicId;
	return 0;
}

static NSString *TGChatActionBarePhraseForKind(TDChatAction *action) {
	TDChatActionKind kind = action.kind;
	if (kind == TDChatActionKindChatActionTyping)
		return TGChatActionTypingVerb();
	if (kind == TDChatActionKindChatActionRecordingVoiceNote)
		return TGStr_Chat_RecordingAudioVerb();
	if (kind == TDChatActionKindChatActionRecordingVideoNote ||
		kind == TDChatActionKindChatActionRecordingVideo)
		return TGStr_Chat_RecordingVideoVerb();
	if (kind == TDChatActionKindChatActionUploadingPhoto)
		return TGStr_Chat_UploadingPhotoVerb();
	if (kind == TDChatActionKindChatActionUploadingDocument || kind == TDChatActionKindChatActionUploadingVideo ||
		kind == TDChatActionKindChatActionUploadingVideoNote || kind == TDChatActionKindChatActionUploadingVoiceNote)
		return TGStr_Chat_UploadingFileVerb();
	if (kind == TDChatActionKindChatActionChoosingSticker)
		return TGStr_Chat_ChoosingStickerVerb();
	if (kind == TDChatActionKindChatActionChoosingLocation)
		return TGStr_Chat_ChoosingLocationVerb();
	if (kind == TDChatActionKindChatActionChoosingContact)
		return TGStr_Chat_ChoosingContactVerb();
	if (kind == TDChatActionKindChatActionStartPlayingGame)
		return TGStr_Chat_PlayingGameVerb();
	if (kind == TDChatActionKindChatActionWatchingAnimations)
		return TGStr_Chat_WatchingAnimationsVerb();
	return nil;
}

static NSArray *TGChatActionSortedSenderKeys(NSDictionary *actionsBySender) {
	return [actionsBySender.allKeys sortedArrayUsingComparator:
			^NSComparisonResult(NSNumber *a, NSNumber *b) {
				double ta = [actionsBySender[a][@"timestamp"] doubleValue];
				double tb = [actionsBySender[b][@"timestamp"] doubleValue];
				if (ta != tb)
					return ta < tb ? NSOrderedAscending : NSOrderedDescending;
				return [a compare:b];
			}];
}

static NSDictionary *TGChatActionFlattenTopics(NSDictionary *actionsByTopic) {
	if (!actionsByTopic.count)
		return nil;
	NSMutableDictionary *flat = [NSMutableDictionary dictionary];
	for (NSDictionary *topicActions in actionsByTopic.allValues) {
		for (NSNumber *senderKey in topicActions) {
			NSDictionary *entry = topicActions[senderKey];
			NSDictionary *existing = flat[senderKey];
			double timestamp = [entry[@"timestamp"] doubleValue];
			double existingTimestamp = [existing[@"timestamp"] doubleValue];
			if (!existing || timestamp >= existingTimestamp)
				flat[senderKey] = entry;
		}
	}
	return flat;
}

static NSString *TGChatActionSenderName(TGClient *client, int64_t senderId, BOOL isChat) {
	if (isChat) {
		NSString *title = [client chatForId:senderId].title;
		return [title isKindOfClass:NSString.class] ? title : @"";
	}
	return [client nameForUserId:senderId];
}

static NSString *TGChatActionDisplayPhrase(TGClient *client, BOOL isGroup, NSDictionary *actionsBySender) {
	if (!actionsBySender.count)
		return @"";

	NSArray *senderKeys = TGChatActionSortedSenderKeys(actionsBySender);
	NSDictionary *firstEntry = actionsBySender[senderKeys.firstObject];

	if (!isGroup)
		return firstEntry[@"phrase"] ?: @"";

	NSUInteger neededNames = MIN(senderKeys.count, (NSUInteger)2);
	NSMutableArray *displayNames = [NSMutableArray arrayWithCapacity:neededNames];
	for (NSUInteger i = 0; i < neededNames; i++) {
		NSNumber *key = senderKeys[i];
		NSDictionary *entry = actionsBySender[key];
		int64_t senderId = [key longLongValue];
		BOOL isChat = [entry[@"isChat"] boolValue];
		NSString *name = TGChatActionSenderName(client, senderId, isChat);
		if (name.length) {
			[displayNames addObject:name];
			continue;
		}
		if (!isChat)
			[client ensureUserNameForChatList:senderId];
		if (senderKeys.count == 1)
			return firstEntry[@"phrase"] ?: @"";
		return TGStr_Chat_TypingMultipleUsers((NSInteger)senderKeys.count);
	}

	NSMutableArray *allPhrases = [NSMutableArray arrayWithCapacity:senderKeys.count];
	for (NSNumber *key in senderKeys)
		[allPhrases addObject:actionsBySender[key][@"phrase"] ?: @""];

	return TGComposeChatActionDisplayPhrase(displayNames, allPhrases);
}

+ (void)handleUpdateChatAction:(TDUpdateChatAction *)update {
	NSString *phrase = TGChatActionBarePhraseForKind(update.action);

	int64_t actingChat = update.chatId;
	int64_t topicId = TGChatActionTopicId(update.topicId);
	int64_t senderId = TGChatActionSenderId(update.senderId);
	BOOL senderIsChat = TGChatActionSenderIsChat(update.senderId);
	NSNumber *chatKey = @(actingChat);
	NSNumber *topicKey = @(topicId);
	NSNumber *senderKey = @(senderId);

	NSMutableDictionary *chatTimers = TGChatActionTimers[chatKey];
	NSMutableDictionary *topicTimers = chatTimers[topicKey];
	[(NSTimer *)topicTimers[senderKey] invalidate];
	[topicTimers removeObjectForKey:senderKey];
	if (!topicTimers.count)
		[chatTimers removeObjectForKey:topicKey];

	NSMutableDictionary *acting = TGChatActionsByChatId[chatKey];
	if (!acting && phrase.length) {
		acting = [NSMutableDictionary dictionary];
		TGChatActionsByChatId[chatKey] = acting;
	}
	NSMutableDictionary *actionsByTopic = acting[@"actionsByTopic"];
	NSMutableDictionary *topicActions = actionsByTopic[topicKey];
	if (phrase.length) {
		if (!actionsByTopic) {
			actionsByTopic = [NSMutableDictionary dictionary];
			acting[@"actionsByTopic"] = actionsByTopic;
		}
		if (!topicActions) {
			topicActions = [NSMutableDictionary dictionary];
			actionsByTopic[topicKey] = topicActions;
		}
		topicActions[senderKey] = @{
			@"phrase" : phrase,
			@"timestamp" : @([NSDate timeIntervalSinceReferenceDate]),
			@"isChat" : @(senderIsChat),
		};
	} else if (topicActions) {
		[topicActions removeObjectForKey:senderKey];
		if (!topicActions.count) {
			[actionsByTopic removeObjectForKey:topicKey];
			if (!actionsByTopic.count)
				[acting removeObjectForKey:@"actionsByTopic"];
		}
	}

	NSString *displayPhrase = phrase;
	if (acting) {
		BOOL isGroup = TGChatIsGroup([[TGClient shared] chatForId:actingChat]);
		displayPhrase = TGChatActionDisplayPhrase([TGClient shared], isGroup, acting[@"actionsByTopic"][topicKey]);
		acting[@"action"] = TGChatActionDisplayPhrase([TGClient shared], isGroup, TGChatActionFlattenTopics(acting[@"actionsByTopic"]));
		[[TGClient shared] rebuildChats];
	}
	TGPostChatAction([TGClient shared], actingChat, topicId, displayPhrase.length ? displayPhrase : nil);

	if (phrase.length) {
		if (!chatTimers) {
			chatTimers = [NSMutableDictionary dictionary];
			TGChatActionTimers[chatKey] = chatTimers;
		}
		if (!topicTimers) {
			topicTimers = [NSMutableDictionary dictionary];
			chatTimers[topicKey] = topicTimers;
		}
		NSTimer *timer = [NSTimer scheduledTimerWithTimeInterval:6.0
														  target:self
														selector:@selector(expireChatActionTimer:)
														userInfo:@{@"chatKey" : chatKey, @"topicKey" : topicKey, @"senderKey" : senderKey}
														 repeats:NO];
		topicTimers[senderKey] = timer;
	}
}

+ (void)invalidateAllChatActionTimers {
	for (NSMutableDictionary *chatTimers in TGChatActionTimers.allValues)
		for (NSMutableDictionary *topicTimers in chatTimers.allValues)
			for (NSTimer *timer in topicTimers.allValues)
				[timer invalidate];
	[TGChatActionTimers removeAllObjects];
}

+ (void)expireChatActionTimer:(NSTimer *)timer {
	NSDictionary *timerInfo = timer.userInfo;
	NSNumber *chatKey = timerInfo[@"chatKey"];
	NSNumber *topicKey = timerInfo[@"topicKey"];
	NSNumber *senderKey = timerInfo[@"senderKey"];

	NSMutableDictionary *chatTimers = TGChatActionTimers[chatKey];
	NSMutableDictionary *topicTimers = chatTimers[topicKey];
	[topicTimers removeObjectForKey:senderKey];
	if (!topicTimers.count)
		[chatTimers removeObjectForKey:topicKey];
	if (!chatTimers.count)
		[TGChatActionTimers removeObjectForKey:chatKey];

	NSMutableDictionary *acting = TGChatActionsByChatId[chatKey];
	NSMutableDictionary *actionsByTopic = acting[@"actionsByTopic"];
	NSMutableDictionary *topicActions = actionsByTopic[topicKey];
	[topicActions removeObjectForKey:senderKey];
	if (!topicActions.count) {
		[actionsByTopic removeObjectForKey:topicKey];
		if (!actionsByTopic.count)
			[acting removeObjectForKey:@"actionsByTopic"];
	}

	NSString *displayPhrase = @"";
	if (acting) {
		BOOL isGroup = TGChatIsGroup([[TGClient shared] chatForId:chatKey.longLongValue]);
		displayPhrase = TGChatActionDisplayPhrase([TGClient shared], isGroup, acting[@"actionsByTopic"][topicKey]);
		acting[@"action"] = TGChatActionDisplayPhrase([TGClient shared], isGroup, TGChatActionFlattenTopics(acting[@"actionsByTopic"]));
		[[TGClient shared] rebuildChats];
	}
	TGPostChatAction([TGClient shared], [chatKey longLongValue], [topicKey longLongValue], displayPhrase.length ? displayPhrase : nil);
}

@end
