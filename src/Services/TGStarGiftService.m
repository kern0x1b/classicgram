#import "TDLib.h"
#import "TGClient.h"
#import "TGStarGiftService.h"

static TDMessageSender *TGStarGiftCurrentUserSender(void) {
	return [[TDMessageSenderUser alloc] initWithUserId:[[TGClient shared].me[@"id"] longLongValue]];
}

static TDFormattedText *TGStarGiftFormattedText(NSString *text) {
	return [[TDFormattedText alloc] initWithText:text ?: @"" entities:[NSArray array]];
}

@implementation TGStarGiftService

+ (void)sendGiftWithId:(int64_t)giftId toUserWithId:(int64_t)userId text:(NSString *)text isPrivate:(BOOL)isPrivate payForUpgrade:(BOOL)payForUpgrade completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion {
	[self sendGiftWithGiftId:giftId
					 ownerId:[[TDMessageSenderUser alloc] initWithUserId:userId]
						text:TGStarGiftFormattedText(text)
				   isPrivate:isPrivate
			   payForUpgrade:payForUpgrade
				  completion:completion];
}

+ (void)sendGiftWithId:(int64_t)giftId toChatWithId:(int64_t)chatId text:(NSString *)text isPrivate:(BOOL)isPrivate payForUpgrade:(BOOL)payForUpgrade completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion {
	[self sendGiftWithGiftId:giftId
					 ownerId:[[TDMessageSenderChat alloc] initWithChatId:chatId]
						text:TGStarGiftFormattedText(text)
				   isPrivate:isPrivate
			   payForUpgrade:payForUpgrade
				  completion:completion];
}

+ (void)buyResoldGiftWithName:(NSString *)name starCount:(int64_t)starCount completion:(void (^)(TDGiftResaleResult *_Nullable result, TDError *_Nullable error))completion {
	[self sendResoldGiftWithGiftName:name ?: @""
							 ownerId:TGStarGiftCurrentUserSender()
							   price:[[TDGiftResalePriceStar alloc] initWithStarCount:starCount]
								text:nil
						   isPrivate:NO
						  completion:completion];
}

+ (void)giftsForResaleWithGiftId:(int64_t)giftId offset:(NSString *)offset limit:(int32_t)limit completion:(void (^)(TDGiftsForResale *_Nullable result, TDError *_Nullable error))completion {
	[self searchGiftsForResaleWithGiftId:giftId
								   order:[[TDGiftForResaleOrderPrice alloc] init]
							 forCrafting:NO
								forStars:YES
							  attributes:[NSArray array]
								  offset:offset ?: @""
								   limit:limit
							  completion:completion];
}

@end
