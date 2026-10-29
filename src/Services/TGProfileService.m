#import "TDLib.h"
#import "TGClient+Contacts.h"
#import "TGClient+Messages.h"
#import "TGClient+ChatState.h"
#import "TGProfileService.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Groups.h"
#import "TGClient+Channels.h"
#import "TGClient+Forums.h"
#import "TGClient+DirectMessages.h"
#import "TGClient+Stories.h"
#import "TGClient+Privacy.h"
#import "TGClient+Account.h"
#import "TGClient+Translation.h"
#import "TGClient+TDSenders.h"
#import "TGAccountDerivation.h"

@implementation TGProfileService

+ (void)ownerAfterLeavingGroup:(int64_t)chatId
					completion:(void (^)(NSString *name, TDError *error))completion {
	[[TGClient shared] ownerAfterLeavingGroup:chatId completion:completion];
}

+ (void)sendContactFirstName:(NSString *)firstName
					 lastName:(NSString *)lastName
						phone:(NSString *)phone
					   userId:(int64_t)userId
					   toChat:(int64_t)chatId {
	[[TGClient shared] sendContactFirstName:firstName
									lastName:lastName
									   phone:phone
									   vcard:@""
									  userId:userId
									  toChat:chatId
									 options:nil];
}

+ (void)setChat:(int64_t)chatId autoDeleteSeconds:(NSInteger)seconds {
	[[TGClient shared] setChat:chatId autoDeleteSeconds:seconds];
}

+ (void)setChat:(int64_t)chatId
	autoDeleteSeconds:(NSInteger)seconds
		   completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setChat:chatId autoDeleteSeconds:seconds completion:completion];
}

+ (NSInteger)autoDeleteSecondsForChat:(int64_t)chatId {
	return [[TGClient shared] autoDeleteSecondsForChat:chatId];
}

+ (void)setSlowModeDelay:(NSInteger)seconds
				 forChat:(int64_t)chatId
			  completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setSlowModeDelay:seconds forChat:chatId completion:completion];
}

+ (void)clearHistoryInChat:(int64_t)chatId {
	[[TGClient shared] clearHistoryInChat:chatId];
}

+ (void)clearHistoryInChat:(int64_t)chatId revoke:(BOOL)revoke completion:(void (^)(TDError *error))completion {
	[[TGClient shared] clearHistoryInChat:chatId revoke:revoke completion:completion];
}

+ (void)setChat:(int64_t)chatId joined:(BOOL)joined completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setChat:chatId joined:joined completion:completion];
}

+ (void)setTitle:(NSString *)title
		 forChat:(int64_t)chatId
	  completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setTitle:title forChat:chatId completion:completion];
}

+ (void)setChat:(int64_t)chatId
	directMessagesGroupEnabled:(BOOL)enabled
					 starCount:(NSInteger)starCount
					completion:(void (^)(BOOL success))completion {
	[[TGClient shared] setChat:chatId directMessagesGroupEnabled:enabled starCount:starCount
						completion:completion];
}

+ (void)setGroup:(int64_t)chatId
	unrestrictBoostCount:(NSInteger)count
			  completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setGroup:chatId unrestrictBoostCount:count completion:completion];
}

+ (void)setGroup:(int64_t)chatId
	mainProfileTab:(NSString *)tab
		completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setGroup:chatId mainProfileTab:tab completion:completion];
}

+ (void)removePhotoForChat:(int64_t)chatId completion:(void (^)(TDError *error))completion {
	[[TGClient shared] removePhotoForChat:chatId completion:completion];
}

+ (void)upgradeBasicGroupToSupergroup:(int64_t)chatId
						   completion:(void (^)(int64_t newChatId, TDError *error))completion {
	[[TGClient shared] upgradeBasicGroupToSupergroup:chatId completion:completion];
}

+ (void)convertGroupToBroadcastGroup:(int64_t)chatId
						  completion:(void (^)(TDError *error))completion {
	[[TGClient shared] convertGroupToBroadcastGroup:chatId completion:completion];
}

+ (void)setDescription:(NSString *)description
			   forChat:(int64_t)chatId
			completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setDescription:description forChat:chatId completion:completion];
}

+ (void)reportGroup:(int64_t)chatId
		   optionId:(NSData *)optionId
			   text:(NSString *)text
		 completion:(void (^)(TDReportChatResult *result, TDError *error))completion {
	[[TGClient shared] reportGroup:chatId optionId:optionId text:text completion:completion];
}

+ (void)setPhotoAtPath:(NSString *)path
			   forChat:(int64_t)chatId
			completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setPhotoAtPath:path forChat:chatId completion:completion];
}

+ (void)setSupergroup:(int64_t)supergroupId
			  isForum:(BOOL)isForum
			  hasTabs:(BOOL)hasTabs
		   completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setSupergroup:supergroupId isForum:isForum hasTabs:hasTabs
						  completion:completion];
}

+ (void)groupInfoForChat:(int64_t)chatId
			  completion:(void (^)(NSDictionary *info, TDError *error))completion {
	[[TGClient shared] groupInfoForChat:chatId completion:completion];
}

+ (void)groupMemberCount:(int64_t)chatId
			  completion:(void (^)(NSInteger count, TDError *error))completion {
	[[TGClient shared] groupMemberCount:chatId completion:completion];
}

+ (void)canGetStatisticsForChat:(int64_t)chatId
					 completion:(void (^)(BOOL canGet, TDError *error))completion {
	[[TGClient shared] canGetStatisticsForChat:chatId completion:completion];
}

+ (void)managementInfoForChat:(int64_t)chatId
				   completion:(void (^)(NSDictionary *info, TDError *error))completion {
	[[TGClient shared] managementInfoForChat:chatId completion:completion];
}

+ (void)boostStatusForChat:(int64_t)chatId
				completion:(void (^)(NSDictionary *status, TDError *error))completion {
	[[TGClient shared] boostStatusForChat:chatId completion:completion];
}

+ (void)channelSignaturesForChat:(int64_t)chatId
					  completion:(void (^)(NSDictionary *info, TDError *error))completion {
	[[TGClient shared] channelSignaturesForChat:chatId completion:completion];
}

+ (void)discussionGroupForChannel:(int64_t)chatId
					   completion:(void (^)(NSNumber *linkedChatId, TDError *error))completion {
	[[TGClient shared] discussionGroupForChannel:chatId completion:completion];
}

+ (void)administratorsInGroup:(int64_t)chatId
				   completion:(void (^)(NSArray *admins, TDError *error))completion {
	[[TGClient shared] administratorsInGroup:chatId completion:completion];
}

+ (void)myAdministratorRightsForChat:(int64_t)chatId
						  completion:(void (^)(TDChatMemberStatus *status, TDError *error))completion {
	[[TGClient shared] myRightsInChat:chatId completion:completion];
}

+ (void)inviteLinkCountsInGroup:(int64_t)chatId
					 completion:(void (^)(NSArray *counts, TDError *error))completion {
	[[TGClient shared] inviteLinkCountsInGroup:chatId completion:completion];
}

+ (void)pendingJoinRequestCountForChat:(int64_t)chatId
							completion:(void (^)(NSInteger count, TDError *error))completion {
	[[TGClient shared] pendingJoinRequestCountForChat:chatId completion:completion];
}

+ (void)membersJoinedViaPrimaryInviteLinkInChat:(int64_t)chatId
										  limit:(NSInteger)limit
									 completion:(void (^)(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *error))completion {
	TGClient *client = [TGClient shared];
	[client membersJoinedViaPrimaryInviteLinkInChat:chatId limit:limit completion:completion];
}

+ (void)primaryInviteLinkForGroup:(int64_t)chatId
					   completion:(void (^)(NSDictionary *link, TDError *error))completion {
	[[TGClient shared] primaryInviteLinkForGroup:chatId completion:completion];
}

+ (void)replacePrimaryInviteLinkForGroup:(int64_t)chatId
							  completion:(void (^)(NSDictionary *link, TDError *error))completion {
	[[TGClient shared] replacePrimaryInviteLinkForGroup:chatId completion:completion];
}

+ (void)setChannelSignaturesForChat:(int64_t)chatId
					   signMessages:(BOOL)sign
				 showAuthorProfiles:(BOOL)showAuthorProfiles
						 completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setChannelSignaturesForChat:chatId signMessages:sign
								showAuthorProfiles:showAuthorProfiles
										completion:completion];
}

+ (void)setChat:(int64_t)chatId
	allHistoryAvailable:(BOOL)available
			 completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setChat:chatId allHistoryAvailable:available completion:completion];
}

+ (void)isAllHistoryAvailableForChat:(int64_t)chatId
						  completion:(void (^)(BOOL available, TDError *error))completion {
	[[TGClient shared] isAllHistoryAvailableForChat:chatId completion:completion];
}

+ (void)setChat:(int64_t)chatId
	hiddenMembers:(BOOL)hidden
	   completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setChat:chatId hiddenMembers:hidden completion:completion];
}

+ (void)setChat:(int64_t)chatId
	antiSpamEnabled:(BOOL)enabled
		 completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setChat:chatId antiSpamEnabled:enabled completion:completion];
}

+ (void)setChat:(int64_t)chatId
	protectedContent:(BOOL)protectedContent
		  completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setChat:chatId protectedContent:protectedContent completion:completion];
}

+ (void)forumTopicRowsForChat:(int64_t)chatId
				   completion:(void (^)(NSArray *topics, TDError *error))completion {
	[[TGClient shared] forumTopicRowsForChat:chatId completion:completion];
}

+ (void)viewAsTopicsForChat:(int64_t)chatId
				 completion:(void (^)(BOOL viewAsTopics, TDError *error))completion {
	[[TGClient shared] viewAsTopicsForChat:chatId completion:completion];
}

+ (void)setViewAsTopics:(BOOL)viewAsTopics
				forChat:(int64_t)chatId
			 completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setViewAsTopics:viewAsTopics forChat:chatId completion:completion];
}

+ (void)suitableDiscussionChatsWithCompletion:(void (^)(NSArray *chats, TDError *error))completion {
	[[TGClient shared] suitableDiscussionChatsWithCompletion:completion];
}

+ (void)setDiscussionGroup:(int64_t)discussionChatId
				forChannel:(int64_t)chatId
				completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setDiscussionGroup:discussionChatId forChannel:chatId completion:completion];
}

+ (void)similarChatsForChat:(int64_t)chatId
				 completion:(void (^)(NSArray *chats, NSInteger totalCount, TDError *error))completion {
	[[TGClient shared] similarChatsForChat:chatId completion:completion];
}

+ (void)similarChatCountForChat:(int64_t)chatId
					 completion:(void (^)(NSInteger count, TDError *error))completion {
	[[TGClient shared] similarChatCountForChat:chatId completion:completion];
}

+ (void)openSimilarChat:(int64_t)openedChatId fromChat:(int64_t)chatId {
	[[TGClient shared] tdOpenChatSimilarChatWithChatId:chatId openedChatId:openedChatId completion:nil];
}

+ (void)setGroup:(int64_t)chatId
	hasAutomaticTranslation:(BOOL)enabled
				 completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setGroup:chatId hasAutomaticTranslation:enabled completion:completion];
}

+ (void)chatsToPostStoriesWithCompletion:(void (^)(NSArray *chats, TDError *error))completion {
	[[TGClient shared] chatsToPostStoriesWithCompletion:completion];
}

+ (void)canPostStoryAsChat:(int64_t)chatId
				completion:(void (^)(BOOL canPost, NSString *reason, TDError *error))completion {
	[[TGClient shared] canPostStoryAsChat:chatId completion:completion];
}

+ (void)postPhotoStoryAtPath:(NSString *)path
					  asChat:(int64_t)chatId
					 caption:(NSString *)caption
					 privacy:(NSString *)privacy
					 userIds:(NSArray *)userIds
				   toProfile:(BOOL)toProfile
				  completion:(void (^)(NSDictionary *story, TDError *error))completion {
	[[TGClient shared] postPhotoStoryAtPath:path asChat:chatId caption:caption privacy:privacy
									userIds:userIds
								  toProfile:toProfile
								 completion:completion];
}

+ (void)reportChatPhoto:(int64_t)chatId
				 fileId:(long long)fileId
				 reason:(NSString *)reason
				   text:(NSString *)text
			 completion:(void (^)(BOOL ok))completion {
	[[TGClient shared] reportChatPhoto:chatId fileId:fileId reason:reason text:text
							completion:completion];
}

+ (void)profileAudiosForUser:(int64_t)userId
					  offset:(NSInteger)offset
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray *audios, TDError *error))completion {
	[[TGClient shared] profileAudiosForUser:userId offset:offset limit:limit
								 completion:^(TDAudios *audios, TDError *error) {
									 if (completion)
										 completion(error ? nil : audios.audios ?: @[], error);
								 }];
}

+ (void)giftsForUser:(int64_t)userId completion:(void (^)(NSArray<TDReceivedGift *> *gifts, TDError *error))completion {
	[[TGClient shared] giftsForUser:userId completion:^(TDReceivedGifts *gifts, TDError *error) {
		if (completion)
			completion(error ? nil : TGAccountGiftsPinnedFirst(gifts), error);
	}];
}

+ (void)chatProfile:(int64_t)chatId completion:(void (^)(NSDictionary *info, TDError *error))completion {
	[[TGClient shared] chatProfile:chatId completion:completion];
}

+ (void)userInfo:(int64_t)userId completion:(void (^)(TDUser *user, TDError *error))completion {
	[[TGClient shared] userInfo:userId completion:completion];
}

+ (void)userProfile:(int64_t)userId completion:(void (^)(TDUserFullInfo *info, TDError *error))completion {
	[[TGClient shared] userProfile:userId completion:completion];
}

+ (void)canSendMessageToUser:(int64_t)userId
				  completion:(void (^)(BOOL canSend, BOOL isPaid, NSInteger starCount,
								 NSString *blockReason, TDError *error))completion {
	[[TGClient shared] canSendMessageToUser:userId completion:completion];
}

+ (void)messageCountInChat:(int64_t)chatId
					filter:(NSString *)filter
				completion:(void (^)(NSInteger count))completion {
	[[TGClient shared] messageCountInChat:chatId filter:filter completion:completion];
}

+ (void)setChat:(int64_t)chatId muted:(BOOL)muted {
	[[TGClient shared] setChat:chatId muted:muted];
}

+ (BOOL)isChatMuted:(int64_t)chatId {
	return [[TGClient shared] isChatMuted:chatId];
}

+ (BOOL)isChatPrivate:(int64_t)chatId {
	return [[TGClient shared] isPrivateChat:chatId];
}

+ (void)setChat:(int64_t)chatId
	translatable:(BOOL)translatable
	  completion:(void (^)(BOOL ok))completion {
	[[TGClient shared] setChat:chatId translatable:translatable completion:completion];
}

+ (BOOL)isChatTranslatable:(int64_t)chatId {
	return [[TGClient shared] isChatTranslatable:chatId];
}

+ (NSNumber *)photoFileIdForChat:(int64_t)chatId {
	return [[TGClient shared] photoFileIdForChat:chatId];
}

+ (void)setGroup:(int64_t)chatId
	stickerSetName:(NSString *)name
		completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setGroup:chatId stickerSetName:name completion:completion];
}

+ (void)membersOfChat:(int64_t)chatId completion:(void (^)(NSArray *members, TDError *error))completion {
	[[TGClient shared] membersOfChat:chatId completion:completion];
}

+ (void)memberCountForChat:(int64_t)chatId completion:(void (^)(NSInteger count))completion {
	[[TGClient shared] memberCountForChat:chatId completion:completion];
}

+ (NSArray *)slowModePresets {
	return [TGClient slowModePresets];
}

@end
