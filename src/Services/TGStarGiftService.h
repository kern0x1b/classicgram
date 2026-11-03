#import <Foundation/Foundation.h>

@class TDError;
@class TDGiftResaleResult;
@class TDGiftsForResale;
@class TDOk;

@interface TGStarGiftService : NSObject

+ (void)sendGiftWithId:(int64_t)giftId toUserWithId:(int64_t)userId text:(NSString *)text isPrivate:(BOOL)isPrivate payForUpgrade:(BOOL)payForUpgrade completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)sendGiftWithId:(int64_t)giftId toChatWithId:(int64_t)chatId text:(NSString *)text isPrivate:(BOOL)isPrivate payForUpgrade:(BOOL)payForUpgrade completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)buyResoldGiftWithName:(NSString *)name starCount:(int64_t)starCount completion:(void (^)(TDGiftResaleResult *_Nullable result, TDError *_Nullable error))completion;
+ (void)giftsForResaleWithGiftId:(int64_t)giftId offset:(NSString *)offset limit:(int32_t)limit completion:(void (^)(TDGiftsForResale *_Nullable result, TDError *_Nullable error))completion;

@end

#import "TGStarGiftService+Facade.h"
