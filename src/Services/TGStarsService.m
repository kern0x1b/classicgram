#import "TDLib.h"
#import "TGStarsService.h"

@implementation TGStarsService

+ (void)disconnectAffiliateProgramWithUrl:(NSString *)url completion:(void (^)(TDConnectedAffiliateProgram *_Nullable result, TDError *_Nullable error))completion {
	[self disconnectAffiliateProgramWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init] url:url completion:completion];
}

+ (void)connectAffiliateProgramForBotWithUserId:(int64_t)botUserId completion:(void (^)(TDConnectedAffiliateProgram *_Nullable result, TDError *_Nullable error))completion {
	[self connectAffiliateProgramWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init] botUserId:botUserId completion:completion];
}

@end
