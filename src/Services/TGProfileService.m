#import "TDLib.h"
#import "TGClient.h"
#import "TGProfileService.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Account.h"
#import "TGClient+TDSenders.h"
#import "TGAccountDerivation.h"

@implementation TGProfileService

+ (void)membersJoinedViaPrimaryInviteLinkInChat:(int64_t)chatId
										  limit:(NSInteger)limit
									 completion:(void (^)(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *error))completion {
	TGClient *client = [TGClient shared];
	[client membersJoinedViaPrimaryInviteLinkInChat:chatId limit:limit completion:completion];
}

+ (void)openSimilarChat:(int64_t)openedChatId fromChat:(int64_t)chatId {
	[[TGClient shared] tdOpenChatSimilarChatWithChatId:chatId openedChatId:openedChatId completion:nil];
}

+ (void)profileAudiosForUser:(int64_t)userId
					  offset:(NSInteger)offset
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray<TDAudio *> *audios, TDError *error))completion {
	[[TGClient shared] profileAudiosForUser:userId offset:offset limit:limit
								 completion:^(TDAudios *audios, TDError *error) {
									 if (completion)
										 completion(error ? nil : audios.audios, error);
								 }];
}

+ (void)giftsForUser:(int64_t)userId completion:(void (^)(NSArray<TDReceivedGift *> *gifts, TDError *error))completion {
	[[TGClient shared] giftsForUser:userId completion:^(TDReceivedGifts *gifts, TDError *error) {
		if (completion)
			completion(error ? nil : TGAccountGiftsPinnedFirst(gifts), error);
	}];
}

@end
