#import "TGClient.h"

@class TDChatAdministrator;
@class TDChatMemberStatus;
@class TDChatPermissions;
@class TDChatInviteLink;
@class TDChatInviteLinkInfo;
@class TDChatInviteLinkMember;
@class TDChatJoinRequest;
@class TDError;
@class TDUser;
@class TDUserFullInfo;

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (ChatManagement)

#pragma mark - title, description, photo

- (void)setTitle:(NSString *)title forChat:(int64_t)chatId
	  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setDescription:(NSString *)description forChat:(int64_t)chatId
			completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setPhotoAtPath:(NSString *)path forChat:(int64_t)chatId
			completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)removePhotoForChat:(int64_t)chatId completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - management snapshot

- (void)managementInfoForChat:(int64_t)chatId
				   completion:(void (^ _Nullable)(NSDictionary *_Nullable info, TDError *_Nullable error))completion;

#pragma mark - administrators and own rights

- (void)administratorsForChat:(int64_t)chatId
				   completion:(void (^_Nullable)(NSArray<TDChatAdministrator *> *administrators, TDError *_Nullable error))completion;

- (void)myRightsInChat:(int64_t)chatId
			completion:(void (^_Nullable)(TDChatMemberStatus *_Nullable status, TDError *_Nullable error))completion;

- (void)canManageInviteLinksInChat:(int64_t)chatId
						completion:(void (^ _Nullable)(BOOL canManage, TDError *_Nullable error))completion;

#pragma mark - permissions

- (void)permissionsForChat:(int64_t)chatId
				completion:(void (^_Nullable)(TDChatPermissions *_Nullable permissions, TDError *_Nullable error))completion;

- (void)setPermissions:(TDChatPermissions *)permissions forChat:(int64_t)chatId
			completion:(void (^_Nullable)(TDError *_Nullable error))completion;

#pragma mark - slow mode

- (void)setSlowModeDelay:(NSInteger)seconds forChat:(int64_t)chatId
			  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

+ (NSArray *)slowModePresets;

#pragma mark - supergroup switches

- (void)setChat:(int64_t)chatId allHistoryAvailable:(BOOL)available
	 completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setChat:(int64_t)chatId joinByRequest:(BOOL)joinByRequest
	 completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setChat:(int64_t)chatId joinToSendMessages:(BOOL)joinToSend
	 completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setChat:(int64_t)chatId signMessages:(BOOL)sign showSender:(BOOL)showSender
	 completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setChat:(int64_t)chatId protectedContent:(BOOL)protectedContent
	 completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setChat:(int64_t)chatId hiddenMembers:(BOOL)hidden
	 completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setChat:(int64_t)chatId antiSpamEnabled:(BOOL)enabled
	 completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)reportNotSpamMessages:(NSArray *)messageIds inChat:(int64_t)chatId
				   completion:(void (^ _Nullable)(NSArray *succeededMessageIds, TDError *_Nullable error))completion;

- (void)reportAntiSpamFalsePositiveForMessage:(int64_t)messageId
									   inChat:(int64_t)chatId
								   completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - invite links

- (void)primaryInviteLinkForChat:(int64_t)chatId
					  completion:(void (^ _Nullable)(NSString *_Nullable link, TDError *_Nullable error))completion;

- (void)replacePrimaryInviteLinkForChat:(int64_t)chatId
							 completion:(void (^_Nullable)(TDChatInviteLink *_Nullable link, TDError *_Nullable error))completion;

- (void)inviteLinksForChat:(int64_t)chatId revoked:(BOOL)revoked
				completion:(void (^_Nullable)(NSArray<TDChatInviteLink *> *links, TDError *_Nullable error))completion;

- (void)createInviteLinkForChat:(int64_t)chatId
						   name:(NSString *)name
				 expirationDate:(NSInteger)expirationDate
					memberLimit:(NSInteger)memberLimit
			   requiresApproval:(BOOL)requiresApproval
					 completion:(void (^_Nullable)(TDChatInviteLink *_Nullable link, TDError *_Nullable error))completion;

- (void)editInviteLink:(NSString *)link
				inChat:(int64_t)chatId
				  name:(NSString *)name
		expirationDate:(NSInteger)expirationDate
		   memberLimit:(NSInteger)memberLimit
	  requiresApproval:(BOOL)requiresApproval
			completion:(void (^_Nullable)(TDChatInviteLink *_Nullable link, TDError *_Nullable error))completion;

- (void)createSubscriptionInviteLinkForChat:(int64_t)chatId
									   name:(NSString *)name
								  starCount:(int64_t)starCount
								 completion:(void (^_Nullable)(TDChatInviteLink *_Nullable link, TDError *_Nullable error))completion;

- (void)editSubscriptionInviteLink:(NSString *)link
							inChat:(int64_t)chatId
							  name:(NSString *)name
						completion:(void (^_Nullable)(TDChatInviteLink *_Nullable link, TDError *_Nullable error))completion;

- (void)revokeInviteLink:(NSString *)link inChat:(int64_t)chatId
			  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)deleteRevokedInviteLink:(NSString *)link inChat:(int64_t)chatId
					 completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)deleteAllRevokedInviteLinksInChat:(int64_t)chatId
							   completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)membersJoinedViaInviteLink:(NSString *)link
							inChat:(int64_t)chatId
							 limit:(NSInteger)limit
						completion:(void (^ _Nullable)(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *_Nullable error))completion;

- (void)membersJoinedViaInviteLink:(NSString *)link
							inChat:(int64_t)chatId
					   afterMember:(TDChatInviteLinkMember *_Nullable)afterMember
							 limit:(NSInteger)limit
						completion:(void (^ _Nullable)(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *_Nullable error))completion;

- (void)membersJoinedViaPrimaryInviteLinkInChat:(int64_t)chatId
										  limit:(NSInteger)limit
									 completion:(void (^ _Nullable)(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *_Nullable error))completion;

#pragma mark - joining by link

- (void)previewInviteLink:(NSString *)link
			   completion:(void (^_Nullable)(TDChatInviteLinkInfo *_Nullable info, TDError *_Nullable error))completion;

- (void)joinChatByInviteLink:(NSString *)link
				  completion:(void (^ _Nullable)(int64_t chatId, BOOL requestSent, NSString *_Nullable errorCode, TDError *_Nullable error))completion;

- (void)inactiveSupergroupChatsWithCompletion:(void (^ _Nullable)(NSArray *chats, TDError *_Nullable error))completion;

- (void)leaveChatForJoinLimit:(int64_t)chatId completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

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

- (void)processAllJoinRequestsInChat:(int64_t)chatId
						  inviteLink:(NSString *)inviteLink
							 approve:(BOOL)approve
						  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)pendingJoinRequestCountForChat:(int64_t)chatId
							completion:(void (^ _Nullable)(NSInteger count, TDError *_Nullable error))completion;

#pragma mark - send as

- (BOOL)parseMessageSender:(NSDictionary *)sender
				   senderId:(int64_t *)outSenderId
					 isChat:(BOOL *)outIsChat;

- (void)availableMessageSendersForChat:(int64_t)chatId
							completion:(void (^ _Nullable)(NSArray *senders, TDError *_Nullable error))completion;

- (void)currentMessageSenderForChat:(int64_t)chatId
						 completion:(void (^ _Nullable)(int64_t senderId, BOOL isChat, TDError *_Nullable error))completion;

- (void)setMessageSenderId:(int64_t)senderId
					isChat:(BOOL)isChat
				   forChat:(int64_t)chatId
				completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - event log

- (void)eventLogForChat:(int64_t)chatId
				  query:(NSString *)query
			fromEventId:(int64_t)fromEventId
				  limit:(NSInteger)limit
				filters:(NSArray *)filters
				userIds:(NSArray *)userIds
			 completion:(void (^ _Nullable)(NSArray *events, TDError *_Nullable error))completion;

#pragma mark - users and profiles

- (void)resolvePhotoFileIdForUserId:(int64_t)userId
						 completion:(void (^ _Nullable)(NSNumber *_Nullable fileId, TDError *_Nullable error))completion;

- (void)statusForUser:(int64_t)userId completion:(void (^ _Nullable)(NSString *status, TDError *_Nullable error))completion;
- (int64_t)savedMessagesChatId;
- (NSNumber *)photoFileIdForUserId:(int64_t)userId;
- (NSString *)photoKeyForUserId:(int64_t)userId;
- (void)cacheProfilePhoto:(TDUser *)user;
- (void)userProfile:(int64_t)userId completion:(void (^ _Nullable)(TDUserFullInfo *info, TDError *_Nullable error))completion;
- (void)chatProfile:(int64_t)chatId completion:(void (^ _Nullable)(NSDictionary *info, TDError *_Nullable error))completion;

#pragma mark - send gate

- (void)canSendInChat:(int64_t)chatId
		   completion:(void (^_Nullable)(BOOL canSend, BOOL isChannel, TDChatPermissions *_Nullable permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *_Nullable error))completion;
- (void)canSendInChat:(int64_t)chatId
				topic:(int64_t)topicId
		   completion:(void (^_Nullable)(BOOL canSend, BOOL isChannel, TDChatPermissions *_Nullable permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *_Nullable error))completion;

#pragma mark - chat membership and history

- (void)deleteChat:(int64_t)chatId;
- (void)deleteChat:(int64_t)chatId revoke:(BOOL)revoke completion:(void (^ _Nullable)(TDError *_Nullable error))completion;
- (void)membersOfChat:(int64_t)chatId completion:(void (^ _Nullable)(NSArray *members, TDError *_Nullable error))completion;
- (void)loadChats;
- (void)pinnedMessageForChat:(int64_t)chatId
				  completion:(void (^ _Nullable)(NSDictionary *_Nullable message, TDError *_Nullable error))completion;
- (void)pinnedMessagesForChat:(int64_t)chatId
					   thread:(int64_t)threadId
				   savedTopic:(int64_t)savedTopicId
				   completion:(void (^ _Nullable)(NSArray *messages, TDError *_Nullable error))completion;
- (BOOL)isChatMuted:(int64_t)chatId;
- (BOOL)isPrivateChat:(int64_t)chatId;
- (void)clearHistoryInChat:(int64_t)chatId;
- (void)clearHistoryInChat:(int64_t)chatId revoke:(BOOL)revoke completion:(void (^ _Nullable)(TDError *_Nullable error))completion;
- (NSInteger)autoDeleteSecondsForChat:(int64_t)chatId;

- (void)setChat:(int64_t)chatId joined:(BOOL)joined completion:(void (^ _Nullable)(TDError *_Nullable error))completion;
- (void)setChat:(int64_t)chatId autoDeleteSeconds:(NSInteger)seconds;
- (void)setChat:(int64_t)chatId autoDeleteSeconds:(NSInteger)seconds completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
