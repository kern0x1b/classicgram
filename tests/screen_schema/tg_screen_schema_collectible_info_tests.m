#import "tg_screen_schema_collectible_info_tests.h"
#import <Foundation/Foundation.h>
#import "TGCollectibleInfoScreen.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"

static NSString *const kTGScreenSchemaCollectibleSentence = @"The username @name was acquired on Fragment on 1 Jan 2027.";

@interface TGScreenSchemaStubCollectibleInfoSource : NSObject <TGCollectibleInfoScreenSource>
@property (nonatomic, copy) NSString *screenTitle;
@property (nonatomic, copy) NSString *infoSentence;
@property (nonatomic, assign) BOOL hasFragmentUrl;
@property (nonatomic, strong) NSMutableArray *calls;
@end

@implementation TGScreenSchemaStubCollectibleInfoSource

- (void)learnMore {
	[self.calls addObject:@"learnMore"];
}

@end

static TGScreenSchemaStubCollectibleInfoSource *TGScreenSchemaCollectibleSource(BOOL hasFragmentUrl) {
	TGScreenSchemaStubCollectibleInfoSource *source = [[TGScreenSchemaStubCollectibleInfoSource alloc] init];
	source.calls = [NSMutableArray array];
	source.screenTitle = @"@name";
	source.infoSentence = kTGScreenSchemaCollectibleSentence;
	source.hasFragmentUrl = hasFragmentUrl;
	return source;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGCollectibleInfoScreenBuild(TGScreenSchemaCollectibleSource(YES));
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"@name"], "the collectible screen takes its title from the data source");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 1, "the collectible screen has one section");

	TGTableSection *info = screen.sections[0];
	TGTestExpectTrue(&outcome, info.header == nil, "the collectible section has no header");
	TGTestExpectTrue(&outcome, [info.footer isEqualToString:kTGScreenSchemaCollectibleSentence],
		"the footer is the sentence the data source gives");
	TGTestExpectEqualInteger(&outcome, info.rows.count, 1, "the learn more row is shown when there is a fragment link");
	TGTableRow *learnMore = info.rows[0];
	TGTestExpectTrue(&outcome, learnMore.kind == TGTableRowKindAction && [learnMore.identifier isEqualToString:@"learn_more"]
		&& [learnMore.title isEqualToString:@"Learn More"], "the learn more row is an action plate titled Learn More");

	return outcome;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestRowHiddenWithoutLink(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGCollectibleInfoScreenBuild(TGScreenSchemaCollectibleSource(NO));
	TGTableSection *info = screen.sections[0];
	TGTestExpectEqualInteger(&outcome, info.rows.count, 0, "the learn more row is hidden without a fragment link");
	TGTestExpectTrue(&outcome, [info.footer isEqualToString:kTGScreenSchemaCollectibleSentence],
		"the section keeps its footer when the row is hidden");

	return outcome;
}

TGTestOutcome TGScreenSchemaCollectibleInfoTestLearnMoreRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubCollectibleInfoSource *source = TGScreenSchemaCollectibleSource(YES);
	TGTableScreen *screen = TGCollectibleInfoScreenBuild(source);
	TGTableRow *learnMore = ((TGTableSection *)screen.sections[0]).rows[0];
	TGTestExpectTrue(&outcome, learnMore.action != nil, "the learn more row carries an action");
	learnMore.action();
	TGTestExpectTrue(&outcome, [[source.calls componentsJoinedByString:@","] isEqualToString:@"learnMore"],
		"tapping the learn more row calls learnMore on the data source");

	return outcome;
}
