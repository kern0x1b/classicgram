#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+Account.h"
#import "TGAccountInfoService.h"

static TDError *TGAccountInfoFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

@implementation TGAccountInfoService

+ (void)accountWithPhoneDetailsWithCompletion:(void (^)(TDUser *_Nullable user, TDPhoneNumberInfo *_Nullable phoneInfo, TDError *_Nullable error))completion {
	[[TGClient shared] accountInfoWithCompletion:^(TDUser *user, TDError *error) {
		if (error != nil) {
			completion(nil, nil, error);
			return;
		}
		if (user == nil) {
			completion(nil, nil, TGAccountInfoFailure(@"missingAccount"));
			return;
		}
		if (user.phoneNumber.length == 0) {
			completion(user, nil, nil);
			return;
		}
		[self phoneNumberInfoWithPhoneNumberPrefix:user.phoneNumber completion:^(TDPhoneNumberInfo *phoneInfo, TDError *phoneError) {
			if (phoneError != nil) {
				completion(user, nil, phoneError);
				return;
			}
			if (phoneInfo.formattedPhoneNumber.length == 0) {
				completion(user, nil, TGAccountInfoFailure(@"missingFormattedPhoneNumber"));
				return;
			}
			completion(user, phoneInfo, nil);
		}];
	}];
}

+ (void)callingCodePrefillWithCompletion:(void (^)(NSString *_Nullable prefill, TDError *_Nullable error))completion {
	[self countryCodeWithCompletion:^(TDText *guessed, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSString *countryCode = guessed.text;
		if (countryCode.length == 0) {
			completion(@"+", nil);
			return;
		}
		[self countriesWithCompletion:^(TDCountries *known, TDError *countriesError) {
			if (countriesError != nil) {
				completion(nil, countriesError);
				return;
			}
			NSString *prefill = @"+";
			for (TDCountryInfo *country in known.countries) {
				if (![country.countryCode isEqualToString:countryCode])
					continue;
				NSArray<NSString *> *calling = country.callingCodes;
				if (calling.count)
					prefill = [NSString stringWithFormat:@"+%@", calling[0]];
				break;
			}
			completion(prefill, nil);
		}];
	}];
}

@end
