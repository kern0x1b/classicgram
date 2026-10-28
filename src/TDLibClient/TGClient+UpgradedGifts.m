#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+UpgradedGifts.h"
#import "TDError.h"
#import "TDGetUpgradedGift.h"
#import "TDGetUpgradedGiftValueInfo.h"
#import "TDUpgradedGift.h"
#import "TDUpgradedGiftBackdrop.h"
#import "TDUpgradedGiftModel.h"
#import "TDUpgradedGiftSymbol.h"
#import "TDUpgradedGiftValueInfo.h"
#import "TDGiftResaleParameters.h"
#import "TGStrings.h"

static TDError *TGUpgradedGiftFailure(NSString *message) {
	return [[TDError alloc] initWithCode:500 message:message];
}

@implementation TGClient (UpgradedGifts)

- (void)upgradedGiftInfoForName:(NSString *)name
					 completion:(void (^)(NSDictionary *, TDError *))completion {
	if (!name.length) {
		if (completion)
			completion(nil, TGUpgradedGiftFailure(TGStr_Login_UnknownError()));
		return;
	}
	[self sendFunction:[[TDGetUpgradedGift alloc] initWithName:name]
		typedCompletion:^(TDUpgradedGift *result, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(nil, error);
				return;
			}
			if (!result.model || !result.symbol || !result.backdrop) {
				completion(nil, TGUpgradedGiftFailure(TGStr_Login_UnknownError()));
				return;
			}
			NSMutableDictionary *out = [NSMutableDictionary dictionary];
			out[@"title"] = result.title;
			out[@"name"] = result.name;
			out[@"number"] = @(result.number);
			out[@"totalCount"] = @(result.totalUpgradedCount);
			out[@"isCrafted"] = @(result.isCrafted);
			out[@"modelName"] = result.model.name;
			out[@"symbolName"] = result.symbol.name;
			out[@"backdropName"] = result.backdrop.name;
			out[@"canSendPurchaseOffer"] = @(result.canSendPurchaseOffer);
			if (result.resaleParameters)
				out[@"resaleStarCount"] = @(result.resaleParameters.starCount);
			out[@"valueCurrency"] = result.valueCurrency;
			out[@"valueAmount"] = @(result.valueAmount);
			out[@"valueUsdAmount"] = @(result.valueUsdAmount);
			completion(out, nil);
		}];
}

- (void)upgradedGiftValueInfoForName:(NSString *)name
						  completion:(void (^)(NSDictionary *, TDError *))completion {
	if (!name.length) {
		if (completion)
			completion(nil, TGUpgradedGiftFailure(TGStr_Login_UnknownError()));
		return;
	}
	[self sendFunction:[[TDGetUpgradedGiftValueInfo alloc] initWithName:name]
		typedCompletion:^(TDUpgradedGiftValueInfo *result, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(nil, error);
				return;
			}
			NSDictionary *value = @{
				@"currency" : result.currency,
				@"value" : @(result.value),
				@"isAverage" : @(result.isValueAverage),
				@"initialSaleDate" : @(result.initialSaleDate),
				@"initialSaleStarCount" : @(result.initialSaleStarCount),
				@"initialSalePrice" : @(result.initialSalePrice),
				@"lastSaleDate" : @(result.lastSaleDate),
				@"lastSalePrice" : @(result.lastSalePrice),
				@"isLastSaleOnFragment" : @(result.isLastSaleOnFragment),
				@"minimumPrice" : @(result.minimumPrice),
				@"averageSalePrice" : @(result.averageSalePrice),
				@"telegramListedCount" : @(result.telegramListedGiftCount),
				@"fragmentListedCount" : @(result.fragmentListedGiftCount),
				@"fragmentUrl" : result.fragmentUrl,
			};
			completion(value, nil);
		}];
}

@end
