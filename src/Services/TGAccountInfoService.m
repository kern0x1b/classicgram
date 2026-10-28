#import "TGAccountInfoService.h"
#import "TGClient+Account.h"
#import "TGClient+Premium.h"
#import "TGFlattenAccount.h"
#import "TDError.h"
#import "TDUser.h"

@implementation TGAccountInfoService

+ (void)accountInfoWithCompletion:(void (^)(NSDictionary *info, TDError *error))completion {
	[[TGClient shared] accountInfoWithCompletion:^(TDUser *user, TDError *error) {
		if (completion)
			completion(error ? nil : TGAccountUserRow(user), error);
	}];
}

+ (BOOL)isPremiumAccount {
	return [[TGClient shared] isPremiumAccount];
}

@end
