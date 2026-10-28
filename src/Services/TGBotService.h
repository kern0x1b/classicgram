#import <Foundation/Foundation.h>

@class TDError;

@interface TGBotService : NSObject

+ (void)botVerificationParametersForBotUserId:(int64_t)botUserId
									completion:(void (^)(NSDictionary *parameters, TDError *error))completion;

+ (void)resolveBotVerificationTargetForUsername:(NSString *)username
									  completion:(void (^)(NSDictionary *target, TDError *error))completion;

+ (void)grantBotVerification:(int64_t)botUserId
				  toTargetId:(int64_t)targetId
				targetIsChat:(BOOL)targetIsChat
		   customDescription:(NSString *)customDescription
				  completion:(void (^)(TDError *error))completion;

+ (void)revokeBotVerification:(int64_t)botUserId
				fromTargetId:(int64_t)targetId
				targetIsChat:(BOOL)targetIsChat
				   completion:(void (^)(TDError *error))completion;

+ (void)botStartLinkInfo:(NSString *)link
			  completion:(void (^)(NSDictionary *info, TDError *error))completion;

+ (void)resolveBotForUsername:(NSString *)username
				   completion:(void (^)(int64_t botUserId, TDError *error))completion;

+ (void)chatsAcceptingBots:(BOOL)channelsOnly
				completion:(void (^)(NSArray *chats))completion;

+ (void)addBot:(int64_t)botUserId
			toChat:(int64_t)chatId
	administratorRights:(NSDictionary *)rights
		 parameter:(NSString *)parameter
		completion:(void (^)(int64_t chatId, TDError *error))completion;

@end
