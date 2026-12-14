#import <Foundation/Foundation.h>

@class TDAudio;
@class TDChatInviteLinkMember;
@class TDError;
@class TDReceivedGift;
@class TDSupergroup;
@class TGGroupInfo;

@interface TGProfileService : NSObject

+ (void)membersJoinedViaPrimaryInviteLinkInChat:(int64_t)chatId
										  limit:(NSInteger)limit
									 completion:(void (^)(NSArray<TDChatInviteLinkMember *> *members,
													NSInteger total, TDError *error))completion;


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

+ (void)groupMemberCount:(int64_t)chatId completion:(void (^ _Nullable)(NSInteger count, TDError *_Nullable error))completion;

+ (void)setChat:(int64_t)chatId
 allHistoryAvailable:(BOOL)available
			changed:(void (^)(void))changed
			 actual:(void (^)(BOOL actual, TDError *_Nullable error))actual
		   finished:(void (^)(TDError *_Nullable error))finished;

+ (void)discussionGroupForChannel:(int64_t)chatId
						   linked:(int64_t (^)(NSNumber *_Nullable linkedChatId, TDError *_Nullable error))linked
							title:(void (^)(int64_t chatId, NSString *_Nullable title, TDError *_Nullable error))title;

+ (void)setDiscussionGroup:(int64_t)discussionChatId
				forChannel:(int64_t)chatId
					changed:(void (^)(void))changed
					  title:(void (^)(int64_t chatId, NSString *_Nullable title, TDError *_Nullable error))title
				   finished:(void (^)(TDError *_Nullable error))finished;

+ (void)setForumMode:(BOOL)isForum
			 forChat:(int64_t)chatId
		lookupFailed:(void (^)(TDError *_Nullable error))lookupFailed
	   notSupergroup:(void (^)(void))notSupergroup
			changed:(void (^)(void))changed
		  topicRows:(void (^)(NSArray *_Nullable topics, TDError *_Nullable error))topicRows
		   finished:(void (^)(TDError *_Nullable error))finished;

>@end

#import "TGProfileService+Facade.h"
