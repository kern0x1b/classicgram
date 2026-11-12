#import "TGBotService.h"
#import "TDLib.h"
#import "TGBase64.h"
#import "TGBotDerivation.h"
#import "TGClient.h"
#import "TGClient+TDSenders.h"

@implementation TGBotService

+ (void)resolveBotForUsername:(NSString *)username
				   completion:(void (^)(int64_t botUserId, TDError *error))completion {
	[self resolveBotVerificationTargetForUsername:username
									   completion:^(TDChat *chat, TDError *error) {
										   if (!completion)
											   return;
										   if (error) {
											   completion(0, error);
											   return;
										   }
										   int64_t botUserId = TGBotPrivateUserId(chat);
										   if (!botUserId) {
											   completion(0, TGBotsFailure(@"notFound"));
											   return;
										   }
										   completion(botUserId, nil);
									   }];
}

+ (void)resolveBotVerificationTargetForUsername:(NSString *)username
									 completion:(void (^)(TDChat *_Nullable chat, TDError *_Nullable error))completion {
	if (!completion)
		return;
	NSString *name = username;
	while ([name hasPrefix:@"@"])
		name = [name substringFromIndex:1];
	if (!name.length) {
		completion(nil, TGBotsFailure(@"notFound"));
		return;
	}
	[[TGClient shared] tdSearchPublicChatWithUsername:name
										   completion:^(TDChat *chat, TDError *error) {
											   if (error) {
												   completion(nil, error);
												   return;
											   }
											   completion(chat, nil);
										   }];
}

+ (void)verificationParametersForBotUserId:(int64_t)botUserId
								completion:(void (^)(TDBotVerificationParameters *_Nullable parameters, TDError *_Nullable error))completion {
	if (!completion)
		return;
	[[TGClient shared] tdGetUserFullInfoWithUserId:botUserId
										completion:^(TDUserFullInfo *full, TDError *error) {
											if (error) {
												completion(nil, error);
												return;
											}
											completion(full.botInfo.verificationParameters, nil);
										}];
}

+ (void)pressCallbackButton:(NSDictionary *)button
					 inChat:(int64_t)chatId
					message:(int64_t)messageId
				 completion:(void (^)(TDCallbackQueryAnswer *_Nullable answer, TDError *_Nullable error))completion {
	[self pressCallbackButton:button
					   inChat:chatId
					  message:messageId
					 password:nil
				   completion:completion];
}

+ (void)pressCallbackButton:(NSDictionary *)button
					 inChat:(int64_t)chatId
					message:(int64_t)messageId
				   password:(NSString *)password
				 completion:(void (^)(TDCallbackQueryAnswer *_Nullable answer, TDError *_Nullable error))completion {
	if (!completion)
		return;
	NSString *kind = button[@"kind"];
	if ([kind isEqualToString:@"callbackGame"]) {
		completion(nil, nil);
		return;
	}
	NSString *data = button[@"data"];
	NSData *bytes = data.length ? TGBase64Decode(data) : nil;
	if (!bytes) {
		completion(nil, TGBotsFailure(@"invalidCallbackData"));
		return;
	}
	TDCallbackQueryPayload *payload = password.length > 0
		? [[TDCallbackQueryPayloadDataWithPassword alloc] initWithPassword:password data:bytes]
		: [[TDCallbackQueryPayloadData alloc] initWithData:bytes];
	[[TGClient shared] tdGetCallbackQueryAnswerWithChatId:chatId
												messageId:messageId
												  payload:payload
											   completion:^(TDCallbackQueryAnswer *answer, TDError *error) {
												   completion(answer, error);
											   }];
}

@end
