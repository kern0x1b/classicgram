#import "TGBotService.h"
#import "TDError.h"
#import "TGClient+Bots.h"

@implementation TGBotService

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

@end
