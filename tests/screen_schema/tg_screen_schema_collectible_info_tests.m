#import "tg_screen_schema_collectible_info_tests.h"
#import <Foundation/Foundation.h>
#import "TGCollectibleInfoFields.h"
#import "TGStrings.h"
#import "TGTableFormat.h"

static const long long kTGScreenSchemaCollectiblePurchase = 1798761600;

static NSString *TGScreenSchemaCollectibleFooter(BOOL phone, long long purchase) {
	NSString *date = TGTableFormatDate(purchase, TGStr_Error_UnreadableData());
	return phone
		? TGStr_CollectibleItemInfo_PhoneText(@"@name", @"Fragment", date, @"", @"5 USD")
		: TGStr_CollectibleItemInfo_UsernameText(@"@name", @"Fragment", date, @"", @"5 USD");
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *footer = TGScreenSchemaCollectibleFooter(NO, kTGScreenSchemaCollectiblePurchase);
	TGTestExpectTrue(&outcome, [footer containsString:@"@name"], "the footer carries the screen title");
	TGTestExpectTrue(&outcome, [footer containsString:@"Fragment"], "the footer carries the store name");
	TGTestExpectTrue(&outcome, [TGCollectibleInfoCryptoText(@"TON", 2000000000) isEqualToString:@"~2.0000 TON"],
		"a crypto amount is shown in billions");
	TGTestExpectTrue(&outcome, [TGCollectibleInfoCryptoText(nil, 2000000000) length] == 0,
		"a missing crypto currency has no crypto text");
	TGTestExpectTrue(&outcome, [TGCollectibleInfoFiatText(500, @"USD") hasSuffix:@"USD"],
		"the fiat text ends with its currency");
	TGTestExpectTrue(&outcome, TGCollectibleInfoFiatText(500, nil) == nil,
		"a missing currency has no fiat text");

	return outcome;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestPhoneSection(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		![TGScreenSchemaCollectibleFooter(YES, kTGScreenSchemaCollectiblePurchase)
			isEqualToString:TGScreenSchemaCollectibleFooter(NO, kTGScreenSchemaCollectiblePurchase)],
		"the phone and username footers are distinct sentences");
	TGTestExpectTrue(&outcome, TGCollectibleInfoPhoneVisible(YES, YES) && !TGCollectibleInfoUsernameVisible(YES, YES),
		"a loaded phone collectible shows the phone section");

	return outcome;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestRowHiddenWithoutLink(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGCollectibleInfoFragmentUrl(@"") == nil,
		"without a fragment link there is no url to open");
	TGTestExpectTrue(&outcome, [TGCollectibleInfoFragmentUrl(@"https://fragment.com") isEqualToString:@"https://fragment.com"],
		"a fragment link is kept as the url to open");

	return outcome;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestLearnMoreRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGCollectibleInfoFragmentUrl(@"https://fragment.com/collectible/1") isEqualToString:@"https://fragment.com/collectible/1"],
		"the learn more action uses the stored fragment url");

	return outcome;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestMissingPurchaseDate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGScreenSchemaCollectibleFooter(NO, 0) containsString:TGStr_Error_UnreadableData()],
		"a missing purchase date shows the unreadable-data text, not an empty date");

	return outcome;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestNotLoadedHasNoSection(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		!TGCollectibleInfoPhoneVisible(NO, YES) && !TGCollectibleInfoUsernameVisible(NO, NO),
		"until the collectible is loaded neither section is visible");

	return outcome;
}
