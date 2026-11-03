#import "TDLib.h"
#import "TGStarsService.h"

@implementation TGStarsService

+ (void)disconnectAffiliateProgramWithUrl:(NSString *)url completion:(void (^)(TDConnectedAffiliateProgram *_Nullable result, TDError *_Nullable error))completion {
	[self disconnectAffiliateProgramWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init] url:url completion:completion];
}

+ (void)connectAffiliateProgramForBotWithUserId:(int64_t)botUserId completion:(void (^)(TDConnectedAffiliateProgram *_Nullable result, TDError *_Nullable error))completion {
	[self connectAffiliateProgramWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init] botUserId:botUserId completion:completion];
}

+ (void)connectedAffiliateProgramsWithCompletion:(void (^)(TDConnectedAffiliatePrograms *_Nullable result, TDError *_Nullable error))completion {
	[self connectedAffiliateProgramsWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init] offset:@"" limit:20 completion:completion];
}

+ (void)suggestedAffiliateProgramsWithCompletion:(void (^)(TDFoundAffiliatePrograms *_Nullable result, TDError *_Nullable error))completion {
	[self searchAffiliateProgramsWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init]
									 sortOrder:[[TDAffiliateProgramSortOrderProfitability alloc] init]
										offset:@""
										 limit:20
									completion:completion];
}

+ (void)clearSavedPaymentInfoWithCompletion:(void (^)(TDError *_Nullable error))completion {
	[self deleteSavedCredentialsWithCompletion:^(__unused TDOk *credentials, TDError *credentialsError) {
		[self deleteSavedOrderInfoWithCompletion:^(__unused TDOk *orderInfo, TDError *orderInfoError) {
			completion(credentialsError ?: orderInfoError);
		}];
	}];
}

@end
