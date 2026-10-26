#import "tg_screen_schema_direct_messages_settings_tests.h"
#import <Foundation/Foundation.h>
#import "TGDirectMessagesSettingsScreen.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"

static NSString *const kTGScreenSchemaDMFooter = @"You will receive 85% of the selected fee for each incoming message.";

@interface TGScreenSchemaStubDirectMessagesSource : NSObject <TGDirectMessagesSettingsScreenSource>
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) BOOL topics;
@property (nonatomic, strong) NSMutableArray *calls;
@end

@implementation TGScreenSchemaStubDirectMessagesSource

- (NSString *)screenTitle {
	return @"Direct Messages";
}

- (BOOL)isEnabled {
	return self.enabled;
}

- (void)setEnabled:(BOOL)on {
	[self.calls addObject:on ? @"enable" : @"disable"];
	_enabled = on;
}

- (BOOL)hasDetailSection {
	return self.enabled;
}

- (BOOL)hasTopicsChat {
	return self.topics;
}

- (NSString *)priceFooterText {
	return kTGScreenSchemaDMFooter;
}

- (NSString *)priceRowDetailText {
	return @"Free";
}

- (void)promptForPrice {
	[self.calls addObject:@"price"];
}

- (void)openTopics {
	[self.calls addObject:@"topics"];
}

@end

static TGScreenSchemaStubDirectMessagesSource *TGScreenSchemaDMSource(BOOL enabled, BOOL topics) {
	TGScreenSchemaStubDirectMessagesSource *source = [[TGScreenSchemaStubDirectMessagesSource alloc] init];
	source.enabled = enabled;
	source.topics = topics;
	source.calls = [NSMutableArray array];
	return source;
}

TGTestOutcome TGScreenSchemaDirectMessagesSettingsTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGDirectMessagesSettingsScreenBuild(TGScreenSchemaDMSource(YES, YES));
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Direct Messages"], "the direct messages screen takes its title from the data source");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 2, "an enabled screen shows the enable and details sections");

	TGTableSection *enable = screen.sections[0];
	TGTestExpectTrue(&outcome, enable.header == nil && enable.footer == nil && enable.rows.count == 1,
		"the enable section is one uncaptioned switch");
	TGTableRow *accept = enable.rows[0];
	TGTestExpectTrue(&outcome, accept.kind == TGTableRowKindSwitch && accept.on && [accept.title isEqualToString:@"Accept Direct Messages"],
		"the accept row is a switch that is on");

	TGTableSection *details = screen.sections[1];
	TGTestExpectTrue(&outcome, [details.footer isEqualToString:kTGScreenSchemaDMFooter], "the details footer is the commission text");
	TGTestExpectEqualInteger(&outcome, details.rows.count, 2, "the price and the open topics rows are shown when there is a topics chat");
	TGTableRow *price = details.rows[0];
	TGTestExpectTrue(&outcome, price.kind == TGTableRowKindDisclosure && [price.title isEqualToString:@"Charge for Messages"]
		&& [price.detail isEqualToString:@"Free"], "the price row is a disclosure titled Charge for Messages showing its detail");
	TGTableRow *topics = details.rows[1];
	TGTestExpectTrue(&outcome, topics.kind == TGTableRowKindDisclosure && [topics.title isEqualToString:@"Open Direct Messages"],
		"the topics row is a disclosure titled Open Direct Messages");

	return outcome;
}

TGTestOutcome TGScreenSchemaDirectMessagesSettingsTestDisabledAndNoTopics(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *disabled = TGDirectMessagesSettingsScreenBuild(TGScreenSchemaDMSource(NO, YES));
	TGTestExpectEqualInteger(&outcome, disabled.sections.count, 1, "a disabled screen shows only the enable section");

	TGTableScreen *noTopics = TGDirectMessagesSettingsScreenBuild(TGScreenSchemaDMSource(YES, NO));
	TGTestExpectEqualInteger(&outcome, ((TGTableSection *)noTopics.sections[1]).rows.count, 1,
		"the open topics row is hidden without a topics chat");

	return outcome;
}

TGTestOutcome TGScreenSchemaDirectMessagesSettingsTestRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubDirectMessagesSource *source = TGScreenSchemaDMSource(YES, YES);
	TGTableScreen *screen = TGDirectMessagesSettingsScreenBuild(source);
	TGTableRow *accept = ((TGTableSection *)screen.sections[0]).rows[0];
	accept.switchChanged(NO);
	TGTableRow *price = ((TGTableSection *)screen.sections[1]).rows[0];
	price.action();
	TGTableRow *topics = ((TGTableSection *)screen.sections[1]).rows[1];
	topics.action();
	TGTestExpectTrue(&outcome, [[source.calls componentsJoinedByString:@","] isEqualToString:@"disable,price,topics"],
		"the accept switch, the price row and the topics row route to the data source in order");

	return outcome;
}
