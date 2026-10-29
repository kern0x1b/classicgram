#import <Foundation/Foundation.h>

@class TDBusinessAwayMessageSettings;
@class TDBusinessGreetingMessageSettings;
@class TDBusinessInfo;
@class TDBusinessOpeningHours;
@class TDError;
@class TDFormattedText;
@class TDSticker;

@interface TGBusinessService : NSObject

+ (void)businessSettingsWithCompletion:(void (^)(TDBusinessInfo *info, TDError *error))completion;

+ (void)setBusinessGreetingMessage:(nullable TDBusinessGreetingMessageSettings *)settings
						completion:(void (^)(TDError *error))completion;

+ (void)setBusinessAwayMessage:(nullable TDBusinessAwayMessageSettings *)settings
					completion:(void (^)(TDError *error))completion;

+ (void)setBusinessAddress:(NSString *)address
				  latitude:(double)latitude
				 longitude:(double)longitude
				  hasPoint:(BOOL)hasPoint
				completion:(void (^)(TDError *error))completion;

+ (void)setBusinessOpeningHours:(nullable TDBusinessOpeningHours *)openingHours
					 completion:(void (^)(TDError *error))completion;

+ (void)setBusinessStartPageTitle:(NSString *)title
						  message:(NSString *)message
						  sticker:(TDSticker *)sticker
					   completion:(void (^)(TDError *error))completion;

+ (void)businessChatLinksWithCompletion:(void (^)(NSArray *links, TDError *error))completion;

+ (void)businessChatLinkCountMaxWithCompletion:(void (^)(NSInteger maxCount, TDError *error))completion;

+ (void)createBusinessChatLinkWithText:(NSString *)text
								 title:(NSString *)title
							completion:(void (^)(NSDictionary *link, TDError *error))completion;

+ (void)editBusinessChatLink:(NSString *)link
						text:(NSString *)text
			   formattedText:(TDFormattedText *)formattedText
					   title:(NSString *)title
				  completion:(void (^)(TDError *error))completion;

+ (void)deleteBusinessChatLink:(NSString *)link
					completion:(void (^)(TDError *error))completion;

+ (void)businessConnectedBotWithCompletion:(void (^)(NSDictionary *bot, TDError *error))completion;

+ (void)setBusinessConnectedBotUserId:(int64_t)botUserId
						   recipients:(NSDictionary *)recipients
							   rights:(NSDictionary *)rights
						   completion:(void (^)(TDError *error))completion;

+ (void)deleteBusinessConnectedBotUserId:(int64_t)botUserId
							  completion:(void (^)(TDError *error))completion;

+ (void)loadQuickReplyShortcuts;

+ (NSArray *)quickReplyShortcuts;

@end
