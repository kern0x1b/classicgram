#import "TGClient.h"

@class TDChatAdministrator;
@class TDChatMemberStatus;
@class TDChatPermissions;
@class TDChatInviteLink;
@class TDChatInviteLinkInfo;
@class TDChatInviteLinkMember;
@class TDChatJoinRequest;
@class TDError;
@class TDMessageSender;
@class TDUser;
@class TDUserFullInfo;

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (ChatManagement)

#pragma mark - title, description, photo

#pragma mark - administrators and own rights

#pragma mark - permissions

#pragma mark - slow mode

#pragma mark - supergroup switches

#pragma mark - invite links

#pragma mark - joining by link

#pragma mark - join requests

- (void)joinRequestsForChat:(int64_t)chatId
				 inviteLink:(NSString *)inviteLink
					  query:(NSString *)query
			  offsetRequest:(TDChatJoinRequest *_Nullable)offsetRequest
					  limit:(NSInteger)limit
				 completion:(void (^_Nullable)(NSArray<TDChatJoinRequest *> *requests, NSInteger total, TDChatJoinRequest *_Nullable nextOffset, TDError *_Nullable error))completion;

- (void)processJoinRequestFromUser:(int64_t)userId
							inChat:(int64_t)chatId
						   approve:(BOOL)approve
						completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)pendingJoinRequestCountForChat:(int64_t)chatId
							completion:(void (^ _Nullable)(NSInteger count, TDError *_Nullable error))completion;

#pragma mark - send as

- (BOOL)parseMessageSender:(TDMessageSender *)sender
				   senderId:(int64_t *)outSenderId
					 isChat:(BOOL *)outIsChat;

#pragma mark - event log

#pragma mark - users and profiles

- (void)statusForUser:(int64_t)userId completion:(void (^ _Nullable)(NSString *status, TDError *_Nullable error))completion;
- (int64_t)savedMessagesChatId;
- (NSNumber *)photoFileIdForUserId:(int64_t)userId;
- (NSString *)photoKeyForUserId:(int64_t)userId;
- (void)cacheProfilePhoto:(TDUser *)user;

#pragma mark - slow mode

- (void)recordSlowModeDelay:(NSInteger)seconds forChat:(int64_t)chatId;

#pragma mark - chat membership and history

- (void)loadChats;
- (void)pinnedMessagesForChat:(int64_t)chatId
					   thread:(int64_t)threadId
				   savedTopic:(int64_t)savedTopicId
				   completion:(void (^ _Nullable)(NSArray *messages, TDError *_Nullable error))completion;
- (BOOL)isChatMuted:(int64_t)chatId;
- (BOOL)isPrivateChat:(int64_t)chatId;
- (NSInteger)autoDeleteSecondsForChat:(int64_t)chatId;

@end

NS_ASSUME_NONNULL_END
