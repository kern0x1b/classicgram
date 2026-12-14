#import "TGChatDerivation.h"
#import "TGTDLibErrorCodes.h"
#import "TGPreferences.h"
#import "TGMessageModel.h"
#import "TGChatManagementDerivation.h"
#import "TGGroupService.h"
#import "TGSecretChatService.h"
#import "TGClient+ChatStore.h"
#import "TDLib.h"
#import "TDRuntime.h"
#import "TGClient+ChatState.h"
#import "TGUserStatusDerivation.h"
#import "TGStrings.h"
#import "TGChatPositions.h"
#import "TGClient+ChatManagement.h"
#import "TGMessageTopic.h"
#import "TGClient+Contacts.h"
#import "TGClient+Groups.h"
#import "TGClient+Forums.h"
#import "TGClient+Private.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+TDSenders.h"
#import "TGDateUtils.h"
#import "TGFlattenChatManagement.h"
#import "TGFlattenContacts.h"
#import "TGFlattenMessages.h"
#import "TGLocalization.h"
#import "TGTDLibInt64.h"

@implementation TGClient (ChatManagement)#pragma mark - shared plumbing

#pragma mark - title, description, photo

#pragma mark - permissions

#pragma mark - slow mode

#pragma mark - supergroup switches

#pragma mark - administrators and own rights

#pragma mark - invite links

#pragma mark - joining by link

#pragma mark - join requests

#pragma mark - send as

- (BOOL)parseMessageSender:(TDMessageSender *)sender
				  senderId:(int64_t *)outSenderId
					isChat:(BOOL *)outIsChat {
	int64_t senderId = 0;
	BOOL isChat = NO;
	BOOL known = NO;
	if ([sender isKindOfClass:TDMessageSenderChat.class]) {
		senderId = ((TDMessageSenderChat *)sender).chatId;
		isChat = YES;
		known = YES;
	} else if ([sender isKindOfClass:TDMessageSenderUser.class]) {
		senderId = ((TDMessageSenderUser *)sender).userId;
		known = YES;
	}
	if (outSenderId)
		*outSenderId = senderId;
	if (outIsChat)
		*outIsChat = isChat;
	return known;
}

#pragma mark - event log

#pragma mark - send gate

#pragma mark - chat membership and history

- (void)pinnedMessagesForChat:(int64_t)chatId
					   thread:(int64_t)threadId
				   savedTopic:(int64_t)savedTopicId
				   completion:(void (^)(NSArray *messages, TDError *error))completion {
	if (!completion)
		return;
	TDMessageTopic *topic = TGTopicMessageTopic(threadId, 0, savedTopicId, [self isForumChat:[self chatForId:chatId]]);
	[self sendFunction:[[TDSearchChatMessages alloc] initWithChatId:chatId topicId:topic query:@""
														   senderId:nil
													  fromMessageId:0
															 offset:0
															  limit:100
															 filter:[[TDSearchMessagesFilterPinned alloc] init]]
		typedCompletion:^(TDFoundChatMessages *result, TDError *error) {
			if (error) {
				completion(@[], error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDMessage *message in result.messages) {
				TGMessagePresentation *presentation = [TGMessagePresentation presentationOfMessage:message context:TGCurrentFlattenContext()];
				if (presentation)
					[out insertObject:presentation atIndex:0];
			}
			completion(out, nil);
		}];
}

- (BOOL)isChatMuted:(int64_t)chatId {
	return [self effectiveMutedForChat:[self chatForId:chatId]];
}

- (BOOL)isPrivateChat:(int64_t)chatId {
	return TGChatIsPrivate([self chatForId:chatId]);
}

- (NSInteger)autoDeleteSecondsForChat:(int64_t)chatId {
	return [self chatForId:chatId].messageAutoDeleteTime;
}

#pragma mark - chats

- (void)loadChats {
	if (self.chatListComplete)
		return;
	self.chatsAtLastLoad = self.chatsById.count;
	NSLog(@"TGClient: loadChats attempt %lu (have %lu)",
		(unsigned long)self.loadChatsAttempts + 1,
		(unsigned long)self.chatsById.count);
	__weak typeof(self) weakLoader = self;
	[self sendFunction:[[TDLoadChats alloc] initWithChatList:[[TDChatListMain alloc] init] limit:50]
		typedCompletion:^(TDOk *ok, TDError *error) {
			TGClient *loader = weakLoader;
			if (!loader)
				return;
			if (error.code == TGTDLibErrorCodeNotFound) {
				loader.chatListComplete = YES;
				NSLog(@"TGClient: chat list complete (%lu)",
					(unsigned long)loader.chatsById.count);
				[loader dropChatsMissingFromServerList];
			} else if (error) {
				NSLog(@"TGClient: loadChats main list failed: %@", error.message);
			}
		}];
	[self sendFunction:[[TDLoadChats alloc] initWithChatList:[[TDChatListArchive alloc] init] limit:50]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (error)
				NSLog(@"TGClient: loadChats archive list failed: %@", error.message);
		}];

	self.loadChatsAttempts++;
	if (self.loadChatsAttempts > 12)
		return;

	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGClient *strongSelf = weakSelf;
			if (strongSelf && !strongSelf.chatListComplete)
				[strongSelf loadChats];
		});
}

NSString *TGDraftText(id draftMessage) {
	if (![draftMessage isKindOfClass:NSDictionary.class])
		return @"";
	id text = ((NSDictionary *)draftMessage)[@"content"][@"text"][@"text"];
	return [text isKindOfClass:NSString.class] ? text : @"";
}

- (void)cacheProfilePhoto:(TDUser *)user {
	if (self.userPhotosById.count > 2000 || self.userPhotoKeysById.count > 2000) {
		[self.userPhotosById removeAllObjects];
		[self.userPhotoKeysById removeAllObjects];
	}

	TDFile *small = user.profilePhoto.small;
	if (small.identifier)
		self.userPhotosById[@(user.identifier)] = @(small.identifier);
	if (small.remote.uniqueId.length)
		self.userPhotoKeysById[@(user.identifier)] = small.remote.uniqueId;
}

- (int64_t)savedMessagesChatId {
	int64_t ownId = self.me.identifier;
	if (ownId != 0)
		return ownId;
	return [TGPreferences savedMessagesChatId];
}

- (void)statusForUser:(int64_t)userId completion:(void (^)(NSString *status, TDError *error))completion {
	[self sendFunction:[[TDGetUser alloc] initWithUserId:userId]
		typedCompletion:^(TDUser *user, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion([TGUserPresence presenceForStatus:user.status].text, nil);
		}];
}

- (NSNumber *)photoFileIdForUserId:(int64_t)userId {
	return self.userPhotosById[@(userId)];
}

- (NSString *)photoKeyForUserId:(int64_t)userId {
	return self.userPhotoKeysById[@(userId)];
}

@end
