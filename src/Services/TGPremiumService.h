#import <Foundation/Foundation.h>

@class TDBusinessFeature;
@class TDError;
@class TDGiveawayInfo;
@class TDMessage;
@class TDOptionValueInteger;
@class TDPremiumFeature;
@class TDPremiumLimit;
@class TDSticker;

@interface TGPremiumService : NSObject

+ (void)pickableEmojiStatusStickersWithCompletion:(void (^)(NSArray<TDSticker *> *_Nullable stickers, TDError *_Nullable error))completion;
+ (void)pickableChatEmojiStatusStickersForChat:(int64_t)chatId completion:(void (^)(NSArray<TDSticker *> *_Nullable stickers, TDError *_Nullable error))completion;
+ (void)setMyEmojiStatusCustomEmojiId:(int64_t)customEmojiId expirationDate:(int32_t)expirationDate completion:(void (^)(TDError *_Nullable error))completion;
+ (void)setChatEmojiStatusCustomEmojiId:(int64_t)customEmojiId expirationDate:(int32_t)expirationDate forChat:(int64_t)chatId completion:(void (^)(TDError *_Nullable error))completion;

+ (void)launchPrepaidGiveawayWithId:(long long)giveawayId inChat:(int64_t)chatId winnerCount:(NSInteger)winnerCount winnersDate:(NSTimeInterval)winnersDate onlyNewMembers:(BOOL)onlyNewMembers hasPublicWinners:(BOOL)hasPublicWinners countryCodes:(NSArray<NSString *> *)countryCodes prizeDescription:(NSString *)prizeDescription stars:(long long)stars completion:(void (^)(TDError *_Nullable error))completion;
+ (void)businessFeaturesWithCompletion:(void (^)(NSArray<TDBusinessFeature *> *_Nullable features, TDError *_Nullable error))completion;
+ (void)giftCodeMessagesWithCompletion:(void (^)(NSArray<TDMessage *> *_Nullable messages, TDError *_Nullable error))completion;
+ (void)premiumUploadLimitAndStarCountWithCompletion:(void (^)(TDOptionValueInteger *_Nullable maxUploadFileSize, TDOptionValueInteger *_Nullable starCount, TDError *_Nullable error))completion;
+ (void)premiumLimitsWithCompletion:(void (^)(NSArray<TDPremiumLimit *> *_Nullable limits, TDError *_Nullable error))completion;
+ (void)premiumFeaturesWithCompletion:(void (^)(NSArray<TDPremiumFeature *> *_Nullable features, TDError *_Nullable error))completion;
+ (void)enteredGiveawaysWithLimit:(NSInteger)limit completion:(void (^)(NSArray<TDMessage *> *_Nullable messages, NSArray<TDGiveawayInfo *> *_Nullable infos, TDError *_Nullable error))completion;
+ (void)giftPremiumToUserWithId:(int64_t)userId months:(NSInteger)months stars:(int64_t)stars message:(NSString *)message completion:(void (^)(TDError *_Nullable error))completion;

@end

#import "TGPremiumService+Facade.h"
