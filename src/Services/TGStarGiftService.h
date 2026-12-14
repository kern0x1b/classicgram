#import <Foundation/Foundation.h>

@class TDError;
@class TDGiftCollection;
@class TDGiftCollections;
@class TDGiftResaleResult;
@class TDGiftsForResale;
@class TDHttpUrl;
@class TDOk;
@class TDOptionValueInteger;
@class TDReceivedGifts;
@class TDUpgradedGift;

@interface TGStarGiftService : NSObject

+ (void)sendGiftWithId:(int64_t)giftId toUserWithId:(int64_t)userId text:(NSString *)text isPrivate:(BOOL)isPrivate payForUpgrade:(BOOL)payForUpgrade completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)sendGiftWithId:(int64_t)giftId toChatWithId:(int64_t)chatId text:(NSString *)text isPrivate:(BOOL)isPrivate payForUpgrade:(BOOL)payForUpgrade completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)buyResoldGiftWithName:(NSString *)name starCount:(int64_t)starCount completion:(void (^)(TDGiftResaleResult *_Nullable result, TDError *_Nullable error))completion;
+ (void)giftsForResaleWithGiftId:(int64_t)giftId offset:(NSString *)offset limit:(int32_t)limit completion:(void (^)(TDGiftsForResale *_Nullable result, TDError *_Nullable error))completion;
+ (void)mintingUrlWithReceivedGiftId:(NSString *)receivedGiftId password:(NSString *)password completion:(void (^)(TDHttpUrl *_Nullable result, TDError *_Nullable error))completion;
+ (void)giftCollectionsWithCompletion:(void (^)(TDGiftCollections *_Nullable result, TDError *_Nullable error))completion;
+ (void)createGiftCollectionWithName:(NSString *)name completion:(void (^)(TDGiftCollection *_Nullable result, TDError *_Nullable error))completion;
+ (void)renameGiftCollectionWithId:(int32_t)collectionId name:(NSString *)name completion:(void (^)(TDGiftCollection *_Nullable result, TDError *_Nullable error))completion;
+ (void)addGiftIds:(NSArray<NSString *> *)giftIds toCollectionWithId:(int32_t)collectionId completion:(void (^)(TDGiftCollection *_Nullable result, TDError *_Nullable error))completion;
+ (void)removeGiftIds:(NSArray<NSString *> *)giftIds fromCollectionWithId:(int32_t)collectionId completion:(void (^)(TDGiftCollection *_Nullable result, TDError *_Nullable error))completion;
+ (void)reorderGiftIds:(NSArray<NSString *> *)giftIds inCollectionWithId:(int32_t)collectionId completion:(void (^)(TDGiftCollection *_Nullable result, TDError *_Nullable error))completion;
+ (void)reorderGiftCollectionsWithIds:(NSArray<NSNumber *> *)collectionIds completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)deleteGiftCollectionWithId:(int32_t)collectionId completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)giftCollectionCountMaxWithCompletion:(void (^)(TDOptionValueInteger *_Nullable result, TDError *_Nullable error))completion;
+ (void)setGiftPinned:(BOOL)pinned receivedGiftId:(NSString *)receivedGiftId completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)receivedGiftsForCurrentUserWithCollectionId:(int32_t)collectionId offset:(NSString *)offset limit:(int32_t)limit completion:(void (^)(TDReceivedGifts *_Nullable result, TDError *_Nullable error))completion;
+ (void)receivedGiftsForChatWithId:(int64_t)chatId offset:(NSString *)offset limit:(int32_t)limit completion:(void (^)(TDReceivedGifts *_Nullable result, TDError *_Nullable error))completion;
+ (void)transferReceivedGiftWithId:(NSString *)receivedGiftId toUserWithId:(int64_t)userId starCount:(int64_t)starCount completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)upgradedGiftInfoWithName:(NSString *)name completion:(void (^)(TDUpgradedGift *_Nullable gift, TDError *_Nullable error))completion;

@end

#import "TGStarGiftService+Facade.h"
