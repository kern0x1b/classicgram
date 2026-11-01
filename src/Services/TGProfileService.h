#import <Foundation/Foundation.h>

@class TDAudio;
@class TDChatInviteLinkMember;
@class TDError;
@class TDReceivedGift;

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

@end

#import "TGProfileService+Facade.h"
