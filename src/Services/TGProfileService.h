#import <Foundation/Foundation.h>

@class TDAudio;
@class TDChatInviteLinkMember;
@class TDError;
@class TDReceivedGift;
@class TDReportChatResult;
@class TDSupergroup;
@class TDUser;
@class TDUserFullInfo;
@class TGGroupInfo;

@interface TGProfileService : NSObject

+ (void)membersJoinedViaPrimaryInviteLinkInChat:(int64_t)chatId
										  limit:(NSInteger)limit
									 completion:(void (^)(NSArray<TDChatInviteLinkMember *> *members,
													NSInteger total, TDError *error))completion;

+ (void)openSimilarChat:(int64_t)openedChatId fromChat:(int64_t)chatId;

+ (void)profileAudiosForUser:(int64_t)userId
					  offset:(NSInteger)offset
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray<TDAudio *> *audios, TDError *error))completion;

+ (void)giftsForUser:(int64_t)userId completion:(void (^)(NSArray<TDReceivedGift *> *gifts, TDError *error))completion;

+ (void)setChat:(int64_t)chatId autoDeleteSeconds:(NSInteger)seconds completion:(void (^)(TDError *error))completion;

+ (void)channelSignaturesForChat:(int64_t)chatId
					  completion:(void (^)(TDSupergroup *_Nullable group, TDError *_Nullable error))completion;

+ (void)managementInfoForChat:(int64_t)chatId
				   completion:(void (^)(TGGroupInfo *_Nullable info, TDError *_Nullable error))completion;

+ (void)chatProfile:(int64_t)chatId
		 completion:(void (^)(TGGroupInfo *_Nullable info, TDError *_Nullable error))completion;

+ (void)reportUserWithId:(int64_t)userId
				optionId:(NSData *)optionId
					text:(NSString *)text
		  chatCompletion:(void (^)(int64_t chatId))chatCompletion
		reportCompletion:(void (^)(TDReportChatResult *result, TDError *error))reportCompletion;

+ (void)userDetailsForUser:(int64_t)userId
			userCompletion:(void (^)(TDUser *user, TDError *error))userCompletion
		 profileCompletion:(void (^)(TDUserFullInfo *info, TDError *error))profileCompletion
		   noteCompletion:(void (^)(NSString *note, TDError *error))noteCompletion
   commonGroupsCompletion:(void (^)(NSArray *chats, TDError *error))commonGroupsCompletion
		   requestsIssued:(void (^)(void))requestsIssued;

+ (void)contactStateOfUser:(int64_t)userId completion:(void (^)(TDUser *user, TDError *error))completion;

+ (void)membersAndProfileOfChat:(int64_t)chatId
			  membersCompletion:(void (^)(NSArray *members, TDError *error))membersCompletion
			  profileCompletion:(void (^)(TGGroupInfo *info, TDError *error))profileCompletion;

+ (void)giftsAndBlockedStateForUser:(int64_t)userId
					giftsCompletion:(void (^)(NSArray<TDReceivedGift *> *gifts, TDError *error))giftsCompletion
				  blockedCompletion:(void (^)(BOOL blocked, TDError *error))blockedCompletion;

+ (void)photoAndFileCountsInChat:(int64_t)chatId
			photoCountCompletion:(void (^)(NSInteger count))photoCountCompletion
			 fileCountCompletion:(void (^)(NSInteger count))fileCountCompletion;

@end

#import "TGProfileService+Facade.h"
