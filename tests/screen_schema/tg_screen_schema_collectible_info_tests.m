#import "tg_screen_schema_collectible_info_tests.h"
#import <Foundation/Foundation.h>
#import "TGCollectibleInfoScreen.h"
#import "TGTableFormat.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"

static const long long kTGScreenSchemaCollectiblePurchase = 1798761600;

static NSString *TGScreenSchemaCollectibleFooter(BOOL phone, long long purchase) {
	return [NSString stringWithFormat:phone
		? @"The phone number @name was acquired on Fragment on %@ for  (5 USD)."
		: @"The username @name was acquired on Fragment on %@ for  (5 USD).",
		TGTableFormatDate(purchase, @"missing")];
}

@interface TGScreenSchemaStubCollectibleInfoSource : NSObject <TGCollectibleInfoScreenSource>
@property (nonatomic, copy) NSString *screenTitle;
@property (nonatomic, assign) long long purchaseTimestamp;
@property (nonatomic, assign) BOOL phone;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL hasFragmentUrl;
@property (nonatomic, strong) NSMutableArray *calls;
@end

@implementation TGScreenSchemaStubCollectibleInfoSource

- (NSString *)storeName {
	return @"Fragment";
}

- (NSString *)cryptoText {
	return @"";
}

- (NSString *)fiatText {
	return @"5 USD";
}

- (long long)purchaseDate {
	return self.purchaseTimestamp;
}

- (BOOL)hasPhoneInfo {
	return self.loaded && self.phone;
}

- (BOOL)hasUsernameInfo {
	return self.loaded && !self.phone;
}

- (void)learnMore {
	[self.calls addObject:@"learnMore"];
}

@end

static TGScreenSchemaStubCollectibleInfoSource *TGScreenSchemaCollectibleSource(BOOL phone, BOOL hasFragmentUrl) {
	TGScreenSchemaStubCollectibleInfoSource *source = [[TGScreenSchemaStubCollectibleInfoSource alloc] init];
	source.calls = [NSMutableArray array];
	source.screenTitle = @"@name";
	source.purchaseTimestamp = kTGScreenSchemaCollectiblePurchase;
	source.phone = phone;
	source.loaded = YES;
	source.hasFragmentUrl = hasFragmentUrl;
	return source;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGCollectibleInfoScreenBuild(TGScreenSchemaCollectibleSource(NO, YES));
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"@name"], "the collectible screen takes its title from the data source");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 1, "a username collectible shows only the username section");

	TGTableSection *info = screen.sections[0];
	TGTestExpectTrue(&outcome, [info.identifier isEqualToString:@"username"], "the section is the username section");
	TGTestExpectTrue(&outcome, info.header == nil, "the collectible section has no header");
	TGTestExpectTrue(&outcome, [info.footer isEqualToString:TGScreenSchemaCollectibleFooter(NO, kTGScreenSchemaCollectiblePurchase)],
		"the footer is the username sentence with the purchase date formatted");
	TGTestExpectEqualInteger(&outcome, info.rows.count, 1, "the learn more row is shown when there is a fragment link");
	TGTableRow *learnMore = info.rows[0];
	TGTestExpectTrue(&outcome, learnMore.kind == TGTableRowKindAction && [learnMore.identifier isEqualToString:@"learn_username"]
		&& [learnMore.title isEqualToString:@"Learn More"], "the learn more row is an action plate titled Learn More");

	return outcome;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestPhoneSection(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGCollectibleInfoScreenBuild(TGScreenSchemaCollectibleSource(YES, YES));
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 1, "a phone collectible shows only the phone section");
	TGTableSection *info = screen.sections[0];
	TGTestExpectTrue(&outcome, [info.identifier isEqualToString:@"phone"], "the section is the phone section");
	TGTestExpectTrue(&outcome, [info.footer isEqualToString:TGScreenSchemaCollectibleFooter(YES, kTGScreenSchemaCollectiblePurchase)],
		"the footer is the phone sentence with the purchase date formatted");
	TGTableRow *learnMore = info.rows[0];
	TGTestExpectTrue(&outcome, [learnMore.identifier isEqualToString:@"learn_phone"], "the phone section has its own learn more row");

	return outcome;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestRowHiddenWithoutLink(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGCollectibleInfoScreenBuild(TGScreenSchemaCollectibleSource(NO, NO));
	TGTableSection *info = screen.sections[0];
	TGTestExpectEqualInteger(&outcome, info.rows.count, 0, "the learn more row is hidden without a fragment link");
	TGTestExpectTrue(&outcome, [info.footer isEqualToString:TGScreenSchemaCollectibleFooter(NO, kTGScreenSchemaCollectiblePurchase)],
		"the section keeps its footer when the row is hidden");

	return outcome;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestLearnMoreRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubCollectibleInfoSource *source = TGScreenSchemaCollectibleSource(NO, YES);
	TGTableScreen *screen = TGCollectibleInfoScreenBuild(source);
	TGTableRow *learnMore = ((TGTableSection *)screen.sections[0]).rows[0];
	TGTestExpectTrue(&outcome, learnMore.action != nil, "the learn more row carries an action");
	learnMore.action();
	TGTestExpectTrue(&outcome, [[source.calls componentsJoinedByString:@","] isEqualToString:@"learnMore"],
		"tapping the learn more row calls learnMore on the data source");

	return outcome;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestMissingPurchaseDate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubCollectibleInfoSource *source = TGScreenSchemaCollectibleSource(NO, YES);
	source.purchaseTimestamp = 0;
	TGTableScreen *screen = TGCollectibleInfoScreenBuild(source);
	NSString *footer = ((TGTableSection *)screen.sections[0]).footer;
	TGTestExpectTrue(&outcome, [footer containsString:@"This information could not be read."],
		"a missing purchase date shows the unreadable-data text the schema names, not an empty date");

	return outcome;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestNotLoadedHasNoSection(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubCollectibleInfoSource *source = TGScreenSchemaCollectibleSource(NO, YES);
	source.loaded = NO;
	TGTableScreen *screen = TGCollectibleInfoScreenBuild(source);
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 0, "until the collectible is loaded no section is shown");

	return outcome;
}
