#import "TGClient.h"

@class TDError;
@class TDFormattedText;
@class TDSticker;

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (Business)

- (void)businessSettingsWithCompletion:(void (^ _Nullable)(NSDictionary * _Nullable settings, TDError * _Nullable error))completion;

- (void)setBusinessGreetingMessage:(NSDictionary *)settings
						completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setBusinessAwayMessage:(NSDictionary *)settings
					completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setBusinessAddress:(NSString *)address
				  latitude:(double)latitude
				 longitude:(double)longitude
				  hasPoint:(BOOL)hasPoint
				completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setBusinessOpeningHoursTimeZoneId:(NSString *)timeZoneId
									 days:(NSArray *)days
							   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setBusinessStartPageTitle:(NSString *)title
						  message:(NSString *)message
						  sticker:(nullable TDSticker *)sticker
					   completion:(void (^_Nullable)(TDError *_Nullable error))completion;

- (void)businessChatLinksWithCompletion:(void (^ _Nullable)(NSArray * _Nullable links, TDError * _Nullable error))completion;

- (void)businessChatLinkCountMaxWithCompletion:(void (^ _Nullable)(NSInteger maxCount, TDError * _Nullable error))completion;

- (void)createBusinessChatLinkWithText:(NSString *)text
								 title:(NSString *)title
							completion:(void (^ _Nullable)(NSDictionary * _Nullable link, TDError * _Nullable error))completion;

- (void)editBusinessChatLink:(NSString *)link
						text:(NSString *)text
			   formattedText:(nullable TDFormattedText *)formattedText
					   title:(NSString *)title
				  completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)deleteBusinessChatLink:(NSString *)link
					completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)businessConnectedBotWithCompletion:(void (^ _Nullable)(NSDictionary * _Nullable bot, TDError * _Nullable error))completion;

- (void)setBusinessConnectedBotUserId:(int64_t)botUserId
						   recipients:(NSDictionary *)recipients
							   rights:(NSDictionary *)rights
						   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)deleteBusinessConnectedBotUserId:(int64_t)botUserId
							  completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
