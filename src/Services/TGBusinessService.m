#import "TGBusinessService.h"
#import "TGClient+Business.h"
#import "TGClient+Messages.h"

@implementation TGBusinessService

+ (void)businessSettingsWithCompletion:(void (^)(NSDictionary *settings, TDError *error))completion {
	[[TGClient shared] businessSettingsWithCompletion:completion];
}

+ (void)setBusinessGreetingMessage:(NSDictionary *)settings
						completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setBusinessGreetingMessage:settings completion:completion];
}

+ (void)setBusinessAwayMessage:(NSDictionary *)settings
					completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setBusinessAwayMessage:settings completion:completion];
}

+ (void)setBusinessAddress:(NSString *)address
				  latitude:(double)latitude
				 longitude:(double)longitude
				  hasPoint:(BOOL)hasPoint
				completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setBusinessAddress:address latitude:latitude longitude:longitude
								 hasPoint:hasPoint
							   completion:completion];
}

+ (void)setBusinessOpeningHoursTimeZoneId:(NSString *)timeZoneId
									 days:(NSArray *)days
							   completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setBusinessOpeningHoursTimeZoneId:timeZoneId days:days completion:completion];
}

+ (void)setBusinessStartPageTitle:(NSString *)title
						  message:(NSString *)message
						  sticker:(NSDictionary *)sticker
					   completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setBusinessStartPageTitle:title message:message sticker:sticker completion:completion];
}

+ (void)businessChatLinksWithCompletion:(void (^)(NSArray *links, TDError *error))completion {
	[[TGClient shared] businessChatLinksWithCompletion:completion];
}

+ (void)businessChatLinkCountMaxWithCompletion:(void (^)(NSInteger maxCount, TDError *error))completion {
	[[TGClient shared] businessChatLinkCountMaxWithCompletion:completion];
}

+ (void)createBusinessChatLinkWithText:(NSString *)text
								 title:(NSString *)title
							completion:(void (^)(NSDictionary *link, TDError *error))completion {
	[[TGClient shared] createBusinessChatLinkWithText:text title:title completion:completion];
}

+ (void)editBusinessChatLink:(NSString *)link
						text:(NSString *)text
			   formattedText:(TDFormattedText *)formattedText
					   title:(NSString *)title
				  completion:(void (^)(TDError *error))completion {
	[[TGClient shared] editBusinessChatLink:link text:text formattedText:formattedText title:title completion:completion];
}

+ (void)deleteBusinessChatLink:(NSString *)link
					completion:(void (^)(TDError *error))completion {
	[[TGClient shared] deleteBusinessChatLink:link completion:completion];
}

+ (void)businessConnectedBotWithCompletion:(void (^)(NSDictionary *bot, TDError *error))completion {
	[[TGClient shared] businessConnectedBotWithCompletion:completion];
}

+ (void)setBusinessConnectedBotUserId:(int64_t)botUserId
						   recipients:(NSDictionary *)recipients
							   rights:(NSDictionary *)rights
						   completion:(void (^)(TDError *error))completion {
	[[TGClient shared] setBusinessConnectedBotUserId:botUserId recipients:recipients
											  rights:rights
										  completion:completion];
}

+ (void)deleteBusinessConnectedBotUserId:(int64_t)botUserId
							  completion:(void (^)(TDError *error))completion {
	[[TGClient shared] deleteBusinessConnectedBotUserId:botUserId completion:completion];
}

+ (void)loadQuickReplyShortcuts {
	[[TGClient shared] loadQuickReplyShortcuts];
}

+ (NSArray *)quickReplyShortcuts {
	return [[TGClient shared] quickReplyShortcuts];
}

@end
