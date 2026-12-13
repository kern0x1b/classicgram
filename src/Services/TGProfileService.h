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

+ (void)groupMemberCount:(int64_t)chatId completion:(void (^ _Nullable)(NSInteger count, TDError *_Nullable error))completion;

@end

#import "TGProfileService+Facade.h"
