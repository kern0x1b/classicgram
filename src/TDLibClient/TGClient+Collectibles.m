#import "TGClient+Private.h"
#import "TGClient+Collectibles.h"
#import "TDLib.h"
#import "TGClient+TDSenders.h"

@interface TGClient (CollectiblesPrivate)
- (void)collectibleItemInfoForType:(TDCollectibleItemType *)type
						completion:(void (^)(NSDictionary *))completion;
@end

@implementation TGClient (Collectibles)

- (void)collectibleItemInfoForType:(TDCollectibleItemType *)type
						completion:(void (^)(NSDictionary *))completion {
	if (!completion)
		return;
	[self tdGetCollectibleItemInfoStrictWithType:type completion:^(TDCollectibleItemInfo *result, TDError *error) {
		if (error) {
			completion(nil);
			return;
		}
		completion(@{
			@"purchaseDate" : @(result.purchaseDate),
			@"currency" : result.currency ?: @"",
			@"amount" : @(result.amount),
			@"cryptocurrency" : result.cryptocurrency ?: @"",
			@"cryptocurrencyAmount" : @(result.cryptocurrencyAmount),
			@"url" : result.url ?: @"",
		});
	}];
}

- (void)collectibleItemInfoForUsername:(NSString *)username
							completion:(void (^)(NSDictionary *))completion {
	if (!username.length) {
		if (completion)
			completion(nil);
		return;
	}
	[self collectibleItemInfoForType:[[TDCollectibleItemTypeUsername alloc] initWithUsername:username]
						  completion:completion];
}

- (void)collectibleItemInfoForPhoneNumber:(NSString *)phoneNumber
							   completion:(void (^)(NSDictionary *))completion {
	if (!phoneNumber.length) {
		if (completion)
			completion(nil);
		return;
	}
	[self collectibleItemInfoForType:[[TDCollectibleItemTypePhoneNumber alloc] initWithPhoneNumber:phoneNumber]
						  completion:completion];
}

@end
