#import "TGCollectibleInfoFields.h"
#import "TGPaymentsDerivation.h"

NSString *TGCollectibleInfoCryptoText(NSString *currency, long long amount) {
	return currency.length && amount > 0
		? [NSString stringWithFormat:@"~%.4f %@", amount / 1000000000.0, currency]
		: @"";
}

NSString *TGCollectibleInfoFiatText(long long amount, NSString *currency) {
	return currency.length ? [NSString stringWithFormat:@"%@ %@", TGPayDecimalAmount(amount, currency), currency] : nil;
}

NSString *TGCollectibleInfoFragmentUrl(NSString *url) {
	return url.length ? url : nil;
}

BOOL TGCollectibleInfoPhoneVisible(BOOL loaded, BOOL phone) {
	return loaded && phone;
}

BOOL TGCollectibleInfoUsernameVisible(BOOL loaded, BOOL phone) {
	return loaded && !phone;
}
