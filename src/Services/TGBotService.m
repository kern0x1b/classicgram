#import "TGBotService.h"
#import "TDError.h"
#import "TGClient+Bots.h"

@implementation TGBotService

+ (void)botVerificationParametersForBotUserId:(int64_t)botUserId
								   completion:(void (^)(NSDictionary *parameters, TDError *error))completion {
	[[TGClient shared] botVerificationParametersForBotUserId:botUserId completion:completion];
}

+ (void)resolveBotVerificationTargetForUsername:(NSString *)username
									  completion:(void (^)(NSDictionary *target, TDError *error))completion {
	[[TGClient shared] resolveBotVerificationTargetForUsername:username completion:completion];
}

+ (void)grantBotVerification:(int64_t)botUserId
				  toTargetId:(int64_t)targetId
				targetIsChat:(BOOL)targetIsChat
		   customDescription:(NSString *)customDescription
				  completion:(void (^)(TDError *error))completion {
	[[TGClient shared] grantBotVerification:botUserId toTargetId:targetId
								targetIsChat:targetIsChat
						   customDescription:customDescription
								  completion:completion];
}

+ (void)revokeBotVerification:(int64_t)botUserId
				fromTargetId:(int64_t)targetId
				targetIsChat:(BOOL)targetIsChat
				   completion:(void (^)(TDError *error))completion {
	[[TGClient shared] revokeBotVerification:botUserId fromTargetId:targetId
								 targetIsChat:targetIsChat
								   completion:completion];
}

+ (void)botStartLinkInfo:(NSString *)link
			  completion:(void (^)(NSDictionary *info, TDError *error))completion {
	[[TGClient shared] botStartLinkInfo:link completion:completion];
}

+ (void)resolveBotForUsername:(NSString *)username
				   completion:(void (^)(int64_t botUserId, TDError *error))completion {
	[[TGClient shared] resolveBotVerificationTargetForUsername:username
												   completion:^(NSDictionary *target, TDError *error) {
													   if (!completion)
														   return;
													   if (error) {
														   completion(0, error);
														   return;
													   }
													   if ([target[@"isChat"] boolValue]) {
														   completion(0, [[TDError alloc] initWithCode:400 message:@"notFound"]);
														   return;
													   }
													   completion([target[@"targetId"] longLongValue], nil);
												   }];
}

+ (void)chatsAcceptingBots:(BOOL)channelsOnly
				completion:(void (^)(NSArray *chats))completion {
	[[TGClient shared] chatsAcceptingBots:channelsOnly completion:completion];
}

+ (void)addBot:(int64_t)botUserId
			toChat:(int64_t)chatId
	administratorRights:(NSDictionary *)rights
		 parameter:(NSString *)parameter
		completion:(void (^)(int64_t chatId, TDError *error))completion {
	[[TGClient shared] addBot:botUserId
					   toChat:chatId
		  administratorRights:rights
					parameter:parameter
				   completion:completion];
}

@end
