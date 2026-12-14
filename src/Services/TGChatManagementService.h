#import <Foundation/Foundation.h>

@class TDChat;
@class TDChatAdministrator;
@class TDChatInviteLink;
@class TDChatInviteLinkInfo;
@class TDChatInviteLinkMember;
@class TDChatJoinRequest;
@class TDChatMemberStatus;
@class TDChatPermissions;
@class TDError;

@interface TGChatManagementService : NSObject

+ (void)setTitle:(NSString *)title forChat:(int64_t)chatId
	  completion:(void (^)(TDError *error))completion;

+ (void)setDescription:(NSString *)description forChat:(int64_t)chatId
			completion:(void (^)(TDError *error))completion;

+ (void)setPhotoAtPath:(NSString *)path forChat:(int64_t)chatId
			completion:(void (^)(TDError *error))completion;

+ (void)removePhotoForChat:(int64_t)chatId completion:(void (^)(TDError *error))completion;

+ (void)permissionsForChat:(int64_t)chatId
				completion:(void (^)(TDChatPermissions *permissions, TDError *error))completion;

+ (void)setPermissions:(TDChatPermissions *)permissions forChat:(int64_t)chatId
			completion:(void (^)(TDError *error))completion;

+ (NSArray *)slowModePresets;

+ (void)setSlowModeDelay:(NSInteger)seconds forChat:(int64_t)chatId
			  completion:(void (^)(TDError *error))completion;

+ (void)setChat:(int64_t)chatId allHistoryAvailable:(BOOL)available
			 completion:(void (^)(TDError *error))completion;

+ (void)setChat:(int64_t)chatId protectedContent:(BOOL)protectedContent
		  completion:(void (^)(TDError *error))completion;

+ (void)setChat:(int64_t)chatId hiddenMembers:(BOOL)hidden
	   completion:(void (^)(TDError *error))completion;

+ (void)setChat:(int64_t)chatId antiSpamEnabled:(BOOL)enabled
		 completion:(void (^)(TDError *error))completion;

+ (void)reportNotSpamMessages:(NSArray *)messageIds inChat:(int64_t)chatId
				   completion:(void (^)(NSArray *succeededMessageIds, TDError *error))completion;

+ (void)reportAntiSpamFalsePositiveForMessage:(int64_t)messageId
									   inChat:(int64_t)chatId
								   completion:(void (^)(TDError *error))completion;

+ (void)administratorsForChat:(int64_t)chatId
				   completion:(void (^)(NSArray<TDChatAdministrator *> *administrators, TDError *error))completion;

+ (void)myRightsInChat:(int64_t)chatId
			completion:(void (^)(TDChatMemberStatus *status, TDError *error))completion;

+ (void)canManageInviteLinksInChat:(int64_t)chatId
						completion:(void (^)(BOOL canManage, TDError *error))completion;

+ (void)primaryInviteLinkForChat:(int64_t)chatId
					  completion:(void (^)(NSString *link, TDError *error))completion;

+ (void)replacePrimaryInviteLinkForChat:(int64_t)chatId
							 completion:(void (^)(TDChatInviteLink *link, TDError *error))completion;

+ (void)inviteLinksForChat:(int64_t)chatId revoked:(BOOL)revoked
				completion:(void (^)(NSArray<TDChatInviteLink *> *links, TDError *error))completion;

+ (void)createInviteLinkForChat:(int64_t)chatId
						   name:(NSString *)name
				 expirationDate:(NSInteger)expirationDate
					memberLimit:(NSInteger)memberLimit
			   requiresApproval:(BOOL)requiresApproval
					 completion:(void (^)(TDChatInviteLink *link, TDError *error))completion;

+ (void)editInviteLink:(NSString *)link
				inChat:(int64_t)chatId
				  name:(NSString *)name
		expirationDate:(NSInteger)expirationDate
		   memberLimit:(NSInteger)memberLimit
	  requiresApproval:(BOOL)requiresApproval
			completion:(void (^)(TDChatInviteLink *link, TDError *error))completion;

+ (void)createSubscriptionInviteLinkForChat:(int64_t)chatId
									   name:(NSString *)name
								  starCount:(int64_t)starCount
								 completion:(void (^)(TDChatInviteLink *link, TDError *error))completion;

+ (void)editSubscriptionInviteLink:(NSString *)link
							inChat:(int64_t)chatId
							  name:(NSString *)name
						completion:(void (^)(TDChatInviteLink *link, TDError *error))completion;

+ (void)revokeInviteLink:(NSString *)link inChat:(int64_t)chatId
			  completion:(void (^)(TDError *error))completion;

+ (void)deleteRevokedInviteLink:(NSString *)link inChat:(int64_t)chatId
					 completion:(void (^)(TDError *error))completion;

+ (void)deleteAllRevokedInviteLinksInChat:(int64_t)chatId
							   completion:(void (^)(TDError *error))completion;

+ (void)membersJoinedViaInviteLink:(NSString *)link
							inChat:(int64_t)chatId
							 limit:(NSInteger)limit
						completion:(void (^)(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *error))completion;

+ (void)membersJoinedViaInviteLink:(NSString *)link
							inChat:(int64_t)chatId
					   afterMember:(TDChatInviteLinkMember *)afterMember
							 limit:(NSInteger)limit
						completion:(void (^)(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *error))completion;

+ (void)membersJoinedViaPrimaryInviteLinkInChat:(int64_t)chatId
										  limit:(NSInteger)limit
									 completion:(void (^)(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *error))completion;

+ (void)previewInviteLink:(NSString *)link
			   completion:(void (^)(TDChatInviteLinkInfo *info, TDError *error))completion;

+ (void)joinChatByInviteLink:(NSString *)link
				  completion:(void (^)(int64_t chatId, BOOL requestSent, NSString *errorCode, TDError *error))completion;

+ (void)inactiveSupergroupChatsWithCompletion:(void (^)(NSArray *chats, TDError *error))completion;

+ (void)joinRequestsForChat:(int64_t)chatId
				 inviteLink:(NSString *)inviteLink
					  query:(NSString *)query
			  offsetRequest:(TDChatJoinRequest *)offset
					  limit:(NSInteger)limit
				 completion:(void (^)(NSArray<TDChatJoinRequest *> *requests, NSInteger total, TDChatJoinRequest *nextOffset, TDError *error))completion;

+ (void)processJoinRequestFromUser:(int64_t)userId
							inChat:(int64_t)chatId
						   approve:(BOOL)approve
						completion:(void (^)(TDError *error))completion;

+ (void)processAllJoinRequestsInChat:(int64_t)chatId
						  inviteLink:(NSString *)inviteLink
							 approve:(BOOL)approve
						  completion:(void (^)(TDError *error))completion;

+ (void)pendingJoinRequestCountForChat:(int64_t)chatId
							completion:(void (^)(NSInteger count, TDError *error))completion;

+ (void)availableMessageSendersForChat:(int64_t)chatId
							completion:(void (^)(NSArray *senders, TDError *error))completion;

+ (void)eventLogForChat:(int64_t)chatId
				  query:(NSString *)query
			fromEventId:(int64_t)fromEventId
				  limit:(NSInteger)limit
				filters:(NSArray *)filters
				userIds:(NSArray *)userIds
			 completion:(void (^)(NSArray *events, TDError *error))completion;

+ (void)canSendInChat:(int64_t)chatId
		   completion:(void (^)(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error))completion;

+ (void)canSendInChat:(int64_t)chatId
				topic:(int64_t)topicId
		   completion:(void (^)(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error))completion;

+ (void)deleteChat:(int64_t)chatId;

+ (void)deleteChat:(int64_t)chatId revoke:(BOOL)revoke completion:(void (^)(TDError *error))completion;

+ (void)setChat:(int64_t)chatId joined:(BOOL)joined completion:(void (^)(TDError *error))completion;

+ (void)clearHistoryInChat:(int64_t)chatId;

+ (void)clearHistoryInChat:(int64_t)chatId revoke:(BOOL)revoke completion:(void (^)(TDError *error))completion;

+ (void)membersOfChat:(int64_t)chatId completion:(void (^)(NSArray *members, TDError *error))completion;

@end
