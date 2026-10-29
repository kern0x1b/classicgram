#import "TGClient.h"

@class TDError;
@class TDPremiumLimit;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGSpeechRecognitionTrialDidChangeNotification;

@interface TGClient (Premium)

#pragma mark - account state

- (BOOL)isPremiumAccount;

+ (BOOL)isPremiumUser:(NSDictionary *)user;

- (void)premiumSubscriptionWithCompletion:(void (^ _Nullable)(NSDictionary * _Nullable info, TDError * _Nullable error))completion;

- (void)premiumOptionsWithCompletion:(void (^ _Nullable)(NSDictionary * _Nullable options, TDError * _Nullable error))completion;

#pragma mark - limits

- (void)premiumLimit:(NSString *)limitType
		  completion:(void (^_Nullable)(TDPremiumLimit *_Nullable limit, TDError *_Nullable error))completion;

- (void)premiumLimitsWithCompletion:(void (^ _Nullable)(NSArray * _Nullable limits, TDError * _Nullable error))completion;

- (void)effectivePremiumLimit:(NSString *)limitType
				   completion:(void (^ _Nullable)(NSInteger value, TDError * _Nullable error))completion;

#pragma mark - feature catalogue

- (void)premiumFeaturesWithCompletion:(void (^ _Nullable)(NSArray * _Nullable features, TDError * _Nullable error))completion;

- (void)businessFeaturesWithCompletion:(void (^ _Nullable)(NSArray * _Nullable features, TDError * _Nullable error))completion;

- (void)viewPremiumFeature:(NSString *)featureType;

- (void)premiumInfoStickerForMonths:(NSInteger)monthCount
						 completion:(void (^ _Nullable)(NSDictionary * _Nullable sticker, TDError * _Nullable error))completion;

#pragma mark - gift codes

- (void)checkGiftCode:(NSString *)code
		   completion:(void (^ _Nullable)(NSDictionary * _Nullable info, TDError * _Nullable error))completion;

- (void)applyGiftCode:(NSString *)code
		   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

#pragma mark - gifting premium

- (void)premiumGiftPaymentOptionsWithCompletion:(void (^ _Nullable)(NSArray * _Nullable options, TDError * _Nullable error))completion;

- (void)giftPremiumToUser:(int64_t)userId
				   months:(NSInteger)months
					stars:(long long)stars
				  message:(NSString *)message
			   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

#pragma mark - giveaways

- (void)giveawayInfoForMessage:(int64_t)messageId
						inChat:(int64_t)chatId
					completion:(void (^ _Nullable)(NSDictionary * _Nullable info, TDError * _Nullable error))completion;

- (void)launchPrepaidGiveaway:(long long)giveawayId
					   inChat:(int64_t)chatId
				  winnerCount:(NSInteger)winnerCount
				  winnersDate:(NSTimeInterval)winnersDate
			   onlyNewMembers:(BOOL)onlyNewMembers
			 hasPublicWinners:(BOOL)hasPublicWinners
				 countryCodes:(NSArray *)countryCodes
			 prizeDescription:(NSString *)prizeDescription
						stars:(long long)stars
				   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)accountGiftCodesWithLimit:(NSInteger)limit
					   completion:(void (^ _Nullable)(NSArray * _Nullable codes, TDError * _Nullable error))completion;

- (void)enteredGiveawaysWithLimit:(NSInteger)limit
					   completion:(void (^ _Nullable)(NSArray * _Nullable giveaways, TDError * _Nullable error))completion;

#pragma mark - channel boosts

- (void)chatBoostStatusForChat:(int64_t)chatId
					completion:(void (^ _Nullable)(NSDictionary * _Nullable status, TDError * _Nullable error))completion;

- (void)chatBoostLinkForChat:(int64_t)chatId
				  completion:(void (^ _Nullable)(NSString * _Nullable url, BOOL isPublic, TDError * _Nullable error))completion;

- (void)availableBoostSlotsWithCompletion:(void (^ _Nullable)(NSArray * _Nullable slots, TDError * _Nullable error))completion;

- (void)boostersInChat:(int64_t)chatId
		 onlyGiftCodes:(BOOL)onlyGiftCodes
				offset:(NSString *)offset
				 limit:(NSInteger)limit
			completion:(void (^ _Nullable)(NSDictionary * _Nullable page, TDError * _Nullable error))completion;

- (void)boostFeaturesForChannel:(BOOL)isChannel
					 completion:(void (^ _Nullable)(NSArray * _Nullable levels, TDError * _Nullable error))completion;

#pragma mark - stars

- (void)starTransactionsWithOffset:(NSString *)offset
							 limit:(NSInteger)limit
						completion:(void (^ _Nullable)(NSDictionary * _Nullable page, TDError * _Nullable error))completion;

#pragma mark - affiliate programs

- (void)connectedAffiliateProgramsWithCompletion:(void (^ _Nullable)(NSArray * _Nullable programs, TDError * _Nullable error))completion;

- (void)suggestedAffiliateProgramsWithCompletion:(void (^ _Nullable)(NSArray * _Nullable programs, TDError * _Nullable error))completion;

- (void)connectAffiliateProgramForBot:(int64_t)botUserId
						   completion:(void (^ _Nullable)(NSString * _Nullable url, TDError * _Nullable error))completion;

- (void)disconnectAffiliateProgramWithUrl:(NSString *)url
							   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

#pragma mark - voice recognition

- (void)recognizeSpeechInMessage:(int64_t)messageId
						  inChat:(int64_t)chatId
					  completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)handleUpdateSpeechRecognitionTrial:(NSDictionary *)update;
- (void)clearSpeechRecognitionTrialForAccountSwitch;

@end

NS_ASSUME_NONNULL_END
