#import <Foundation/Foundation.h>

@class TDAudio;
@class TDChatInviteLinkMember;
@class TDChatMemberStatus;
@class TDError;
@class TDReceivedGift;
@class TDReportChatResult;
@class TDUser;
@class TDUserFullInfo;

@interface TGProfileService : NSObject

+ (void)ownerAfterLeavingGroup:(int64_t)chatId
					completion:(void (^)(NSString *name, TDError *error))completion;

+ (void)sendContactFirstName:(NSString *)firstName
					 lastName:(NSString *)lastName
						phone:(NSString *)phone
					   userId:(int64_t)userId
					   toChat:(int64_t)chatId;

+ (void)setChat:(int64_t)chatId autoDeleteSeconds:(NSInteger)seconds;

+ (void)setChat:(int64_t)chatId
	autoDeleteSeconds:(NSInteger)seconds
		   completion:(void (^)(TDError *error))completion;

+ (NSInteger)autoDeleteSecondsForChat:(int64_t)chatId;

+ (void)setSlowModeDelay:(NSInteger)seconds
				 forChat:(int64_t)chatId
			  completion:(void (^)(TDError *error))completion;

+ (void)clearHistoryInChat:(int64_t)chatId;

+ (void)clearHistoryInChat:(int64_t)chatId revoke:(BOOL)revoke completion:(void (^)(TDError *error))completion;

+ (void)setChat:(int64_t)chatId joined:(BOOL)joined completion:(void (^)(TDError *error))completion;

+ (void)setTitle:(NSString *)title
		 forChat:(int64_t)chatId
	  completion:(void (^)(TDError *error))completion;

+ (void)setChat:(int64_t)chatId
	directMessagesGroupEnabled:(BOOL)enabled
					 starCount:(NSInteger)starCount
					completion:(void (^)(BOOL success))completion;

+ (void)setGroup:(int64_t)chatId
	unrestrictBoostCount:(NSInteger)count
			  completion:(void (^)(TDError *error))completion;

+ (void)setGroup:(int64_t)chatId
	mainProfileTab:(NSString *)tab
		completion:(void (^)(TDError *error))completion;

+ (void)removePhotoForChat:(int64_t)chatId completion:(void (^)(TDError *error))completion;

+ (void)upgradeBasicGroupToSupergroup:(int64_t)chatId
						   completion:(void (^)(int64_t newChatId, TDError *error))completion;

+ (void)convertGroupToBroadcastGroup:(int64_t)chatId
						  completion:(void (^)(TDError *error))completion;

+ (void)setDescription:(NSString *)description
			   forChat:(int64_t)chatId
			completion:(void (^)(TDError *error))completion;

+ (void)reportGroup:(int64_t)chatId
		   optionId:(NSData *)optionId
			   text:(NSString *)text
		 completion:(void (^)(TDReportChatResult *result, TDError *error))completion;

+ (void)setPhotoAtPath:(NSString *)path
			   forChat:(int64_t)chatId
			completion:(void (^)(TDError *error))completion;

+ (void)setSupergroup:(int64_t)supergroupId
			  isForum:(BOOL)isForum
			  hasTabs:(BOOL)hasTabs
		   completion:(void (^)(TDError *error))completion;

+ (void)groupInfoForChat:(int64_t)chatId
			  completion:(void (^)(NSDictionary *info, TDError *error))completion;

+ (void)groupMemberCount:(int64_t)chatId
			  completion:(void (^)(NSInteger count, TDError *error))completion;

+ (void)canGetStatisticsForChat:(int64_t)chatId
					 completion:(void (^)(BOOL canGet, TDError *error))completion;

+ (void)managementInfoForChat:(int64_t)chatId
				   completion:(void (^)(NSDictionary *info, TDError *error))completion;

+ (void)boostStatusForChat:(int64_t)chatId
				completion:(void (^)(NSDictionary *status, TDError *error))completion;

+ (void)channelSignaturesForChat:(int64_t)chatId
					  completion:(void (^)(NSDictionary *info, TDError *error))completion;

+ (void)discussionGroupForChannel:(int64_t)chatId
					   completion:(void (^)(NSNumber *linkedChatId, TDError *error))completion;

+ (void)administratorsInGroup:(int64_t)chatId
				   completion:(void (^)(NSArray *admins, TDError *error))completion;

+ (void)myAdministratorRightsForChat:(int64_t)chatId
						  completion:(void (^)(TDChatMemberStatus *status, TDError *error))completion;

+ (void)inviteLinkCountsInGroup:(int64_t)chatId
					 completion:(void (^)(NSArray *counts, TDError *error))completion;

+ (void)pendingJoinRequestCountForChat:(int64_t)chatId
							completion:(void (^)(NSInteger count, TDError *error))completion;

+ (void)membersJoinedViaPrimaryInviteLinkInChat:(int64_t)chatId
										  limit:(NSInteger)limit
									 completion:(void (^)(NSArray<TDChatInviteLinkMember *> *members,
													NSInteger total, TDError *error))completion;

+ (void)primaryInviteLinkForGroup:(int64_t)chatId
					   completion:(void (^)(NSDictionary *link, TDError *error))completion;

+ (void)replacePrimaryInviteLinkForGroup:(int64_t)chatId
							  completion:(void (^)(NSDictionary *link, TDError *error))completion;

+ (void)setChannelSignaturesForChat:(int64_t)chatId
					   signMessages:(BOOL)sign
				 showAuthorProfiles:(BOOL)showAuthorProfiles
						 completion:(void (^)(TDError *error))completion;

+ (void)setChat:(int64_t)chatId
	allHistoryAvailable:(BOOL)available
			 completion:(void (^)(TDError *error))completion;

+ (void)isAllHistoryAvailableForChat:(int64_t)chatId
						  completion:(void (^)(BOOL available, TDError *error))completion;

+ (void)setChat:(int64_t)chatId
	hiddenMembers:(BOOL)hidden
	   completion:(void (^)(TDError *error))completion;

+ (void)setChat:(int64_t)chatId
	antiSpamEnabled:(BOOL)enabled
		 completion:(void (^)(TDError *error))completion;

+ (void)setChat:(int64_t)chatId
	protectedContent:(BOOL)protectedContent
		  completion:(void (^)(TDError *error))completion;

+ (void)forumTopicRowsForChat:(int64_t)chatId
				   completion:(void (^)(NSArray *topics, TDError *error))completion;

+ (void)viewAsTopicsForChat:(int64_t)chatId
				 completion:(void (^)(BOOL viewAsTopics, TDError *error))completion;

+ (void)setViewAsTopics:(BOOL)viewAsTopics
				forChat:(int64_t)chatId
			 completion:(void (^)(TDError *error))completion;

+ (void)suitableDiscussionChatsWithCompletion:(void (^)(NSArray *chats, TDError *error))completion;

+ (void)setDiscussionGroup:(int64_t)discussionChatId
				forChannel:(int64_t)chatId
				completion:(void (^)(TDError *error))completion;

+ (void)similarChatsForChat:(int64_t)chatId
				 completion:(void (^)(NSArray *chats, NSInteger totalCount, TDError *error))completion;

+ (void)similarChatCountForChat:(int64_t)chatId
					 completion:(void (^)(NSInteger count, TDError *error))completion;

+ (void)openSimilarChat:(int64_t)openedChatId fromChat:(int64_t)chatId;

+ (void)setGroup:(int64_t)chatId
	hasAutomaticTranslation:(BOOL)enabled
				 completion:(void (^)(TDError *error))completion;

+ (void)chatsToPostStoriesWithCompletion:(void (^)(NSArray *chats, TDError *error))completion;

+ (void)canPostStoryAsChat:(int64_t)chatId
				completion:(void (^)(BOOL canPost, NSString *reason, TDError *error))completion;

+ (void)postPhotoStoryAtPath:(NSString *)path
					  asChat:(int64_t)chatId
					 caption:(NSString *)caption
					 privacy:(NSString *)privacy
					 userIds:(NSArray *)userIds
				   toProfile:(BOOL)toProfile
				  completion:(void (^)(NSDictionary *story, TDError *error))completion;

+ (void)reportChatPhoto:(int64_t)chatId
				 fileId:(long long)fileId
				 reason:(NSString *)reason
				   text:(NSString *)text
			 completion:(void (^)(BOOL ok))completion;

+ (void)profileAudiosForUser:(int64_t)userId
					  offset:(NSInteger)offset
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray<TDAudio *> *audios, TDError *error))completion;

+ (void)giftsForUser:(int64_t)userId completion:(void (^)(NSArray<TDReceivedGift *> *gifts, TDError *error))completion;

+ (void)chatProfile:(int64_t)chatId completion:(void (^)(NSDictionary *info, TDError *error))completion;

+ (void)userInfo:(int64_t)userId completion:(void (^)(TDUser *user, TDError *error))completion;

+ (void)userProfile:(int64_t)userId completion:(void (^)(TDUserFullInfo *info, TDError *error))completion;

+ (void)canSendMessageToUser:(int64_t)userId
				  completion:(void (^)(BOOL canSend, BOOL isPaid, NSInteger starCount,
								 NSString *blockReason, TDError *error))completion;

+ (void)messageCountInChat:(int64_t)chatId
					filter:(NSString *)filter
				completion:(void (^)(NSInteger count))completion;

+ (void)setChat:(int64_t)chatId muted:(BOOL)muted;

+ (BOOL)isChatMuted:(int64_t)chatId;

+ (BOOL)isChatPrivate:(int64_t)chatId;

+ (void)setChat:(int64_t)chatId
	translatable:(BOOL)translatable
	  completion:(void (^)(BOOL ok))completion;

+ (BOOL)isChatTranslatable:(int64_t)chatId;

+ (NSNumber *)photoFileIdForChat:(int64_t)chatId;

+ (void)setGroup:(int64_t)chatId
	stickerSetName:(NSString *)name
		completion:(void (^)(TDError *error))completion;

+ (void)membersOfChat:(int64_t)chatId completion:(void (^)(NSArray *members, TDError *error))completion;

+ (void)memberCountForChat:(int64_t)chatId completion:(void (^)(NSInteger count))completion;

+ (NSArray *)slowModePresets;

@end
