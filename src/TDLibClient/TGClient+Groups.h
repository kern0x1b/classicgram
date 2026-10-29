#import "TGClient.h"

NS_ASSUME_NONNULL_BEGIN

@class TDError;
@class TDUser;
@class TDCanTransferOwnershipResult;
@class TDCheckChatUsernameResult;
@class TDReportChatResult;

@interface TGClient (Groups)

#pragma mark - creating groups

- (void)createBasicGroupWithTitle:(NSString *)title
						  userIds:(NSArray *)userIds
					   completion:(void (^ _Nullable)(int64_t chatId, NSArray *failedUserIds, TDError *_Nullable error))completion;

- (void)createSupergroupWithTitle:(NSString *)title
					  description:(NSString *)description
						isChannel:(BOOL)isChannel
						  isForum:(BOOL)isForum
					   completion:(void (^ _Nullable)(int64_t chatId, TDError *_Nullable error))completion;

- (void)upgradeBasicGroupToSupergroup:(int64_t)chatId
						   completion:(void (^ _Nullable)(int64_t newChatId, TDError *_Nullable error))completion;

#pragma mark - group info

- (void)groupInfoForChat:(int64_t)chatId
			  completion:(void (^ _Nullable)(NSDictionary *_Nullable info, TDError *_Nullable error))completion;

- (void)setGroupChat:(int64_t)chatId title:(NSString *)title
		  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setGroupChat:(int64_t)chatId description:(NSString *)description
		  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setGroupChat:(int64_t)chatId photoAtPath:(NSString *)path
		  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - members

- (void)membersInGroup:(int64_t)chatId
				filter:(NSString * _Nullable)filter
				offset:(NSInteger)offset
				 limit:(NSInteger)limit
			completion:(void (^ _Nullable)(NSArray *members, NSInteger totalCount, TDError *_Nullable error))completion;

- (void)searchMembersInGroup:(int64_t)chatId
					   query:(NSString *)query
					  filter:(NSString * _Nullable)filter
					   limit:(NSInteger)limit
				  completion:(void (^ _Nullable)(NSArray *members, TDError *_Nullable error))completion;

- (void)mentionCandidatesInGroup:(int64_t)chatId
						   query:(NSString *)query
						   limit:(NSInteger)limit
					  completion:(void (^_Nullable)(NSArray<TDUser *> *candidates, TDError *_Nullable error))completion;

- (void)memberStatusOfUser:(int64_t)userId
				   inGroup:(int64_t)chatId
				completion:(void (^ _Nullable)(NSDictionary *_Nullable member, TDError *_Nullable error))completion;

- (void)administratorRightsOfUser:(int64_t)userId
						  inGroup:(int64_t)chatId
					   completion:(void (^ _Nullable)(NSDictionary *_Nullable rights, NSString *_Nullable status,
									  BOOL canBeEdited, NSString *_Nullable customTitle, TDError *_Nullable error))completion;

- (void)permissionsOfUser:(int64_t)userId
				  inGroup:(int64_t)chatId
			   completion:(void (^ _Nullable)(NSDictionary *_Nullable permissions, BOOL isRestricted, NSInteger untilDate, TDError *_Nullable error))completion;

- (void)myAdministratorRightsInGroup:(int64_t)chatId
						  completion:(void (^ _Nullable)(NSDictionary *_Nullable rights, NSString *_Nullable status, TDError *_Nullable error))completion;

- (NSArray *)administratorRightKeys;

- (NSArray *)memberPermissionKeys;

- (void)groupMemberCount:(int64_t)chatId
			  completion:(void (^ _Nullable)(NSInteger count, TDError *_Nullable error))completion;

- (void)addMembers:(NSArray *)userIds
		   toGroup:(int64_t)chatId
		completion:(void (^ _Nullable)(NSArray *failedUserIds, TDError *_Nullable error))completion;

- (void)removeMember:(int64_t)userId
		   fromGroup:(int64_t)chatId
		  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)banMember:(int64_t)userId
		  inGroup:(int64_t)chatId
		untilDate:(NSInteger)untilDate
	 revokeMessages:(BOOL)revokeMessages
		completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)unbanMember:(int64_t)userId
			inGroup:(int64_t)chatId
		 completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)deleteAllMessagesFromUser:(int64_t)userId
						  inGroup:(int64_t)chatId
					   completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)restrictMember:(int64_t)userId
			   inGroup:(int64_t)chatId
		   permissions:(NSDictionary *)permissions
			 untilDate:(NSInteger)untilDate
			completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - administrators

- (void)administratorsInGroup:(int64_t)chatId
				   completion:(void (^ _Nullable)(NSArray *admins, TDError *_Nullable error))completion;

- (void)promoteMember:(int64_t)userId
			  inGroup:(int64_t)chatId
			   rights:(NSDictionary *)rights
		  customTitle:(NSString *)customTitle
		   completion:(void (^ _Nullable)(TDError *_Nullable statusError, TDError *_Nullable tagError))completion;

- (void)setMemberTag:(NSString *)tag
			 forUser:(int64_t)userId
			 inGroup:(int64_t)chatId
		  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)dismissAdmin:(int64_t)userId
			 inGroup:(int64_t)chatId
		  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)transferOwnershipOfGroup:(int64_t)chatId
						  toUser:(int64_t)userId
						password:(NSString *)password
					  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)canTransferOwnershipWithCompletion:(void (^ _Nullable)(TDCanTransferOwnershipResult *_Nullable result, TDError *_Nullable error))completion;

- (void)ownerAfterLeavingGroup:(int64_t)chatId
					completion:(void (^ _Nullable)(NSString *_Nullable name, TDError *_Nullable error))completion;

#pragma mark - default permissions

- (void)defaultPermissionsInGroup:(int64_t)chatId
					   completion:(void (^ _Nullable)(NSDictionary *_Nullable permissions, TDError *_Nullable error))completion;

- (void)setDefaultPermissions:(NSDictionary *)permissions
					  inGroup:(int64_t)chatId
				   completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - public groups

- (void)checkGroupUsername:(NSString *)username
				   forChat:(int64_t)chatId
				completion:(void (^ _Nullable)(TDCheckChatUsernameResult *_Nullable result, TDError *_Nullable error))completion;

- (void)setGroupChat:(int64_t)chatId username:(NSString *)username
		  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setGroupChat:(int64_t)chatId username:(NSString *)username
			  active:(BOOL)active
		  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)reorderUsernames:(NSArray *)usernames forGroup:(int64_t)chatId
			  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setGroup:(int64_t)chatId unrestrictBoostCount:(NSInteger)count
		  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setGroup:(int64_t)chatId hasAutomaticTranslation:(BOOL)enabled
			 completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setGroup:(int64_t)chatId mainProfileTab:(NSString *)tab
		completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)createdPublicChatsWithCompletion:(void (^ _Nullable)(NSArray *chats, TDError *_Nullable error))completion;

#pragma mark - invite links

- (void)primaryInviteLinkForGroup:(int64_t)chatId
					   completion:(void (^ _Nullable)(NSDictionary *_Nullable link, TDError *_Nullable error))completion;

- (void)replacePrimaryInviteLinkForGroup:(int64_t)chatId
							  completion:(void (^ _Nullable)(NSDictionary *_Nullable link, TDError *_Nullable error))completion;

- (void)editInviteLink:(NSString *)inviteLink
			   inGroup:(int64_t)chatId
				  name:(NSString *)name
		expirationDate:(NSInteger)expirationDate
		   memberLimit:(NSInteger)memberLimit
	createsJoinRequest:(BOOL)createsJoinRequest
			completion:(void (^ _Nullable)(NSDictionary *_Nullable link, TDError *_Nullable error))completion;

- (void)revokeInviteLink:(NSString *)inviteLink
				 inGroup:(int64_t)chatId
			  completion:(void (^ _Nullable)(NSDictionary *_Nullable link, TDError *_Nullable error))completion;

- (void)membersJoinedViaInviteLink:(NSString *)inviteLink
						   inGroup:(int64_t)chatId
							 limit:(NSInteger)limit
						completion:(void (^ _Nullable)(NSArray *members, TDError *_Nullable error))completion;

- (void)inviteLinkCountsInGroup:(int64_t)chatId
					 completion:(void (^ _Nullable)(NSArray *counts, TDError *_Nullable error))completion;

#pragma mark - joining

- (void)processJoinRequestFromUser:(int64_t)userId
						   inGroup:(int64_t)chatId
						   approve:(BOOL)approve
						completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - group settings

- (void)setGroup:(int64_t)chatId allHistoryAvailable:(BOOL)available
			 completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setGroup:(int64_t)chatId hiddenMembers:(BOOL)hidden
	   completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setGroup:(int64_t)chatId aggressiveAntiSpam:(BOOL)enabled
			completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)reportSpamMessages:(NSArray *)messageIds inGroup:(int64_t)chatId
				completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setGroup:(int64_t)chatId signMessages:(BOOL)sign
	  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setGroup:(int64_t)chatId joinToSend:(BOOL)joinToSend
	joinByRequest:(BOOL)joinByRequest
	   completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setGroup:(int64_t)chatId isForum:(BOOL)isForum
	  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)convertGroupToBroadcastGroup:(int64_t)chatId
						  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)setGroup:(int64_t)chatId stickerSetName:(NSString *)name
		completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - reporting

- (void)reportGroup:(int64_t)chatId
		   optionId:(NSData *)optionId
			   text:(NSString *)text
		 completion:(void (^ _Nullable)(TDReportChatResult *_Nullable result, TDError *_Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
