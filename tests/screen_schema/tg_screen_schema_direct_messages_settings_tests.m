#import "tg_screen_schema_direct_messages_settings_tests.h"
#import <Foundation/Foundation.h>
#import "TGDirectMessagesSettingsScreen.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"

@class UIViewController;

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

- (NSString *)starCountText {
	return @"0";
}

- (void)setStarCount:(NSString *)value completion:(void (^)(BOOL success))completion {
	[self.calls addObject:[@"price:" stringByAppendingString:value]];
	completion(YES);
}

- (void)openTopics {
	[self.calls addObject:@"topics"];
}

@end

@interface TGScreenSchemaDMOwner : NSObject <TGTableScreenOwner>
@property (nonatomic, strong) NSMutableArray *prompts;
@end

@implementation TGScreenSchemaDMOwner

- (void)screen:(TGTableScreen *)screen requestFinishedWithPolicy:(TGTableRequestPolicy)policy errorText:(NSString *)errorText {
}

- (void)screen:(TGTableScreen *)screen confirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button perform:(void (^)(void))perform {
}

- (void)screen:(TGTableScreen *)screen promptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(TGTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform {
	NSString *keyboardName = keyboard == TGTableKeyboardNumber ? @"number" : @"text";
	[self.prompts addObject:[NSString stringWithFormat:@"%@|%@|%@|%@|%@", title, message, keyboardName, initial, button]];
	perform(@"55");
}

- (void)screen:(TGTableScreen *)screen openURL:(NSString *)url {
}

- (void)screen:(TGTableScreen *)screen pushController:(UIViewController *)controller {
}

@end

static TGScreenSchemaStubDirectMessagesSource *TGScreenSchemaDMSource(BOOL enabled, BOOL topics) {
	TGScreenSchemaStubDirectMessagesSource *source = [[TGScreenSchemaStubDirectMessagesSource alloc] init];
	source.enabled = enabled;
	source.topics = topics;
	source.calls = [NSMutableArray array];
	return source;
}

static TGScreenSchemaDMOwner *TGScreenSchemaDMOwnerNew(void) {
	TGScreenSchemaDMOwner *owner = [[TGScreenSchemaDMOwner alloc] init];
	owner.prompts = [NSMutableArray array];
	return owner;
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

TGTestOutcome TGScreenSchemaDirectMessagesSettingsTestPricePrompt(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubDirectMessagesSource *source = TGScreenSchemaDMSource(YES, NO);
	TGScreenSchemaDMOwner *owner = TGScreenSchemaDMOwnerNew();
	TGTableScreen *screen = TGDirectMessagesSettingsScreenBuild(source);
	screen.owner = owner;
	TGTableRow *price = ((TGTableSection *)screen.sections[1]).rows[0];
	price.action();
	TGTestExpectTrue(&outcome, [[owner.prompts componentsJoinedByString:@";"]
		isEqualToString:@"Direct Messages Price|You will receive 85% of the selected fee for each incoming message.|number|0|Save"],
		"the price prompt asks for a number with the commission text and the current price");
	TGTestExpectTrue(&outcome, [[source.calls componentsJoinedByString:@","] isEqualToString:@"price:55"],
		"saving the price prompt sets the star count from the entered text");

	return outcome;
}

TGTestOutcome TGScreenSchemaDirectMessagesSettingsTestRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubDirectMessagesSource *source = TGScreenSchemaDMSource(YES, YES);
	TGScreenSchemaDMOwner *owner = TGScreenSchemaDMOwnerNew();
	TGTableScreen *screen = TGDirectMessagesSettingsScreenBuild(source);
	screen.owner = owner;
	TGTableRow *accept = ((TGTableSection *)screen.sections[0]).rows[0];
	accept.switchChanged(NO);
	TGTableRow *price = ((TGTableSection *)screen.sections[1]).rows[0];
	price.action();
	TGTableRow *topics = ((TGTableSection *)screen.sections[1]).rows[1];
	topics.action();
	TGTestExpectTrue(&outcome, [[source.calls componentsJoinedByString:@","] isEqualToString:@"disable,price:55,topics"],
		"the accept switch, the price prompt and the topics row route to the data source in order");

	return outcome;
}
