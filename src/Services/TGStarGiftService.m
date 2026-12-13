#import "TDLib.h"
#import "TGTDLibErrorCodes.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGStarGiftService.h"

static TDMessageSender *TGStarGiftCurrentUserSender(void) {
	return [[TDMessageSenderUser alloc] initWithUserId:[[TGClient shared].me[@"id"] longLongValue]];
}

static TDFormattedText *TGStarGiftFormattedText(NSString *text) {
	return [[TDFormattedText alloc] initWithText:text entities:[NSArray array]];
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
	[self sendResoldGiftWithGiftName:name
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
								forGrams:NO
							  forFragment:NO
							  attributes:[NSArray array]
								  offset:offset
								   limit:limit
							  completion:completion];
}

+ (void)giftCollectionsWithCompletion:(void (^)(TDGiftCollections *_Nullable result, TDError *_Nullable error))completion {
	[self giftCollectionsWithOwnerId:TGStarGiftCurrentUserSender() completion:completion];
}

+ (void)createGiftCollectionWithName:(NSString *)name completion:(void (^)(TDGiftCollection *_Nullable result, TDError *_Nullable error))completion {
	[self createGiftCollectionWithOwnerId:TGStarGiftCurrentUserSender() name:name receivedGiftIds:[NSArray array] completion:completion];
}

+ (void)renameGiftCollectionWithId:(int32_t)collectionId name:(NSString *)name completion:(void (^)(TDGiftCollection *_Nullable result, TDError *_Nullable error))completion {
	[self setGiftCollectionNameWithOwnerId:TGStarGiftCurrentUserSender() collectionId:collectionId name:name completion:completion];
}

+ (void)addGiftIds:(NSArray<NSString *> *)giftIds toCollectionWithId:(int32_t)collectionId completion:(void (^)(TDGiftCollection *_Nullable result, TDError *_Nullable error))completion {
	[self addGiftCollectionGiftsWithOwnerId:TGStarGiftCurrentUserSender() collectionId:collectionId receivedGiftIds:giftIds completion:completion];
}

+ (void)removeGiftIds:(NSArray<NSString *> *)giftIds fromCollectionWithId:(int32_t)collectionId completion:(void (^)(TDGiftCollection *_Nullable result, TDError *_Nullable error))completion {
	[self removeGiftCollectionGiftsWithOwnerId:TGStarGiftCurrentUserSender() collectionId:collectionId receivedGiftIds:giftIds completion:completion];
}

+ (void)reorderGiftIds:(NSArray<NSString *> *)giftIds inCollectionWithId:(int32_t)collectionId completion:(void (^)(TDGiftCollection *_Nullable result, TDError *_Nullable error))completion {
	[self reorderGiftCollectionGiftsWithOwnerId:TGStarGiftCurrentUserSender() collectionId:collectionId receivedGiftIds:giftIds completion:completion];
}

+ (void)reorderGiftCollectionsWithIds:(NSArray<NSNumber *> *)collectionIds completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion {
	[self reorderGiftCollectionsWithOwnerId:TGStarGiftCurrentUserSender() collectionIds:collectionIds completion:completion];
}

+ (void)deleteGiftCollectionWithId:(int32_t)collectionId completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion {
	[self deleteGiftCollectionWithOwnerId:TGStarGiftCurrentUserSender() collectionId:collectionId completion:completion];
}

+ (void)giftCollectionCountMaxWithCompletion:(void (^)(TDOptionValueInteger *_Nullable result, TDError *_Nullable error))completion {
	[self getOptionWithName:@"gift_collection_count_max" completion:^(TDOptionValue *_Nullable value, TDError *_Nullable error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (![value isKindOfClass:TDOptionValueInteger.class] || ((TDOptionValueInteger *)value).value <= 0) {
			completion(nil, [[TDError alloc] initWithCode:TGTDLibErrorCodeNotFound message:@"GIFT_COLLECTION_COUNT_MAX_UNAVAILABLE"]);
			return;
		}
		completion((TDOptionValueInteger *)value, nil);
	}];
}

+ (void)setGiftPinned:(BOOL)pinned receivedGiftId:(NSString *)receivedGiftId completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion {
	[self pinnedReceivedGiftIdsFromOffset:@"" accumulated:[NSMutableArray array] completion:^(NSArray<NSString *> *_Nullable pinnedIds, TDError *_Nullable error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSMutableArray<NSString *> *ids = [NSMutableArray array];
		if (pinned)
			[ids addObject:receivedGiftId];
		for (NSString *otherId in pinnedIds) {
			if (![otherId isEqualToString:receivedGiftId])
				[ids addObject:otherId];
		}
		[self setPinnedGiftsWithOwnerId:TGStarGiftCurrentUserSender() receivedGiftIds:ids completion:completion];
	}];
}

+ (void)pinnedReceivedGiftIdsFromOffset:(NSString *)offset accumulated:(NSMutableArray<NSString *> *)accumulated completion:(void (^)(NSArray<NSString *> *_Nullable pinnedIds, TDError *_Nullable error))completion {
	[self receivedGiftsWithOwnerId:TGStarGiftCurrentUserSender() collectionId:0 offset:offset limit:100 completion:^(TDReceivedGifts *_Nullable result, TDError *_Nullable error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		for (TDReceivedGift *received in result.gifts) {
			if (received.isPinned)
				[accumulated addObject:received.receivedGiftId];
		}
		if (result.nextOffset.length) {
			[self pinnedReceivedGiftIdsFromOffset:result.nextOffset accumulated:accumulated completion:completion];
			return;
		}
		completion([accumulated copy], nil);
	}];
}

+ (void)receivedGiftsForCurrentUserWithCollectionId:(int32_t)collectionId offset:(NSString *)offset limit:(int32_t)limit completion:(void (^)(TDReceivedGifts *_Nullable result, TDError *_Nullable error))completion {
	[self receivedGiftsWithOwnerId:TGStarGiftCurrentUserSender() collectionId:collectionId offset:offset limit:limit completion:completion];
}

+ (void)receivedGiftsForChatWithId:(int64_t)chatId offset:(NSString *)offset limit:(int32_t)limit completion:(void (^)(TDReceivedGifts *_Nullable result, TDError *_Nullable error))completion {
	[self receivedGiftsWithOwnerId:[[TDMessageSenderChat alloc] initWithChatId:chatId] collectionId:0 offset:offset limit:limit completion:completion];
}

+ (void)transferReceivedGiftWithId:(NSString *)receivedGiftId toUserWithId:(int64_t)userId starCount:(int64_t)starCount completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion {
	[self transferGiftWithReceivedGiftId:receivedGiftId newOwnerId:[[TDMessageSenderUser alloc] initWithUserId:userId] starCount:starCount completion:completion];
}

+ (void)upgradedGiftInfoWithName:(NSString *)name completion:(void (^)(TDUpgradedGift *_Nullable gift, TDError *_Nullable error))completion {
	[self upgradedGiftWithName:name completion:^(TDUpgradedGift *gift, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (!gift.model || !gift.symbol || !gift.backdrop) {
			completion(nil, [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()]);
			return;
		}
		completion(gift, nil);
	}];
}

// A temporary password lets the account mint a gift without asking for the 2-step password again. The schema
// accepts 60 to 86400 seconds; five minutes covers one minting action.
static const int32_t TGStarGiftTemporaryPasswordValidFor = 300;

+ (void)mintingUrlWithReceivedGiftId:(NSString *)receivedGiftId password:(NSString *)password completion:(void (^)(TDHttpUrl *_Nullable result, TDError *_Nullable error))completion {
	[self temporaryPasswordStateWithCompletion:^(TDTemporaryPasswordState *state, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (state.hasPassword) {
			[self giftMintingUrlWithReceivedGiftId:receivedGiftId completion:completion];
			return;
		}
		[self createTemporaryPasswordWithPassword:password validFor:TGStarGiftTemporaryPasswordValidFor completion:^(TDTemporaryPasswordState *created, TDError *createError) {
			if (createError != nil) {
				completion(nil, createError);
				return;
			}
			[self giftMintingUrlWithReceivedGiftId:receivedGiftId completion:completion];
		}];
	}];
}

@end
