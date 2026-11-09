#import <Foundation/Foundation.h>

@class TDBotVerificationParameters;
@class TDCallbackQueryAnswer;
@class TDChat;
@class TDError;

@interface TGBotService : NSObject

+ (void)resolveBotForUsername:(NSString *)username
				   completion:(void (^)(int64_t botUserId, TDError *error))completion;

+ (void)resolveBotVerificationTargetForUsername:(NSString *)username
									 completion:(void (^)(TDChat *_Nullable chat, TDError *_Nullable error))completion;

+ (void)verificationParametersForBotUserId:(int64_t)botUserId
								completion:(void (^)(TDBotVerificationParameters *_Nullable parameters, TDError *_Nullable error))completion;

+ (void)pressCallbackButton:(NSDictionary *)button
					 inChat:(int64_t)chatId
					message:(int64_t)messageId
				 completion:(void (^)(TDCallbackQueryAnswer *_Nullable answer, TDError *_Nullable error))completion;

+ (void)pressCallbackButton:(NSDictionary *)button
					 inChat:(int64_t)chatId
					message:(int64_t)messageId
				   password:(NSString *)password
				 completion:(void (^)(TDCallbackQueryAnswer *_Nullable answer, TDError *_Nullable error))completion;

@end

#import "TGBotService+Facade.h"
