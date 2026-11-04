#import <Foundation/Foundation.h>

@class TDConnectedAffiliateProgram;
@class TDConnectedAffiliatePrograms;
@class TDError;
@class TDFoundAffiliatePrograms;
@class TDGiftSettings;
@class TDInputInvoice;
@class TDStarSubscriptions;
@class TDStarTransactions;
@class TDTransactionDirection;

@interface TGStarsService : NSObject

+ (void)disconnectAffiliateProgramWithUrl:(NSString *)url completion:(void (^)(TDConnectedAffiliateProgram *_Nullable result, TDError *_Nullable error))completion;
+ (void)connectAffiliateProgramForBotWithUserId:(int64_t)botUserId completion:(void (^)(TDConnectedAffiliateProgram *_Nullable result, TDError *_Nullable error))completion;
+ (void)connectedAffiliateProgramsWithCompletion:(void (^)(TDConnectedAffiliatePrograms *_Nullable result, TDError *_Nullable error))completion;
+ (void)suggestedAffiliateProgramsWithCompletion:(void (^)(TDFoundAffiliatePrograms *_Nullable result, TDError *_Nullable error))completion;
+ (void)clearSavedPaymentInfoWithCompletion:(void (^)(TDError *_Nullable error))completion;
+ (void)giftSettingsWithCompletion:(void (^)(TDGiftSettings *_Nullable settings, TDError *_Nullable error))completion;
+ (void)setGiftSettings:(TDGiftSettings *)settings completion:(void (^)(TDGiftSettings *_Nullable settings, TDError *_Nullable error))completion;
+ (void)setNewChatPrivacyStarCount:(int64_t)starCount completion:(void (^)(TDError *_Nullable error))completion;
+ (void)payStarsPaymentFormWithInputInvoice:(TDInputInvoice *)invoice formId:(int64_t)formId completion:(void (^)(TDError *_Nullable error))completion;
+ (void)unlockPaidMediaInMessage:(int64_t)messageId inChat:(int64_t)chatId starCount:(long long)starCount completion:(void (^)(TDError *_Nullable error))completion;
+ (void)starBalanceWithCompletion:(void (^)(long long stars, TDError *_Nullable error))completion;
+ (void)starTransactionsWithDirection:(TDTransactionDirection *)direction offset:(NSString *)offset limit:(NSInteger)limit completion:(void (^)(TDStarTransactions *_Nullable result, TDError *_Nullable error))completion;
+ (void)starSubscriptionsWithCompletion:(void (^)(TDStarSubscriptions *_Nullable result, TDError *_Nullable error))completion;

@end

#import "TGStarsService+Facade.h"
