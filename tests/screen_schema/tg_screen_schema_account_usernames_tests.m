#import "tg_screen_schema_account_usernames_tests.h"
#import <Foundation/Foundation.h>
#import "TGAccountUsernamesScreen.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"

static NSString *const kTGScreenSchemaUsernamesActiveFooter = @"The first username is shown as the primary. Tap a username to move it to the top or turn it off. Your editable username cannot be turned off.";
static NSString *const kTGScreenSchemaUsernamesDisabledFooter = @"Tap a username to turn it back on.";

@interface TGScreenSchemaStubUsernamesSource : NSObject <TGAccountUsernamesScreenSource>
@property (nonatomic, strong) NSArray *activeNames;
@property (nonatomic, strong) NSArray *disabledNames;
@end

@implementation TGScreenSchemaStubUsernamesSource

- (NSString *)activeHeader {
	return [NSString stringWithFormat:@"Active %lu", (unsigned long)self.activeNames.count];
}

- (NSString *)disabledHeader {
	return [NSString stringWithFormat:@"Disabled %lu", (unsigned long)self.disabledNames.count];
}

- (BOOL)hasDisabled {
	return self.disabledNames.count > 0;
}

- (NSArray *)activeRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger index = 0; index < self.activeNames.count; index++) {
		NSString *name = self.activeNames[index];
		[rows addObject:[TGTableRow linkRowWithIdentifier:[NSString stringWithFormat:@"active_%lu", (unsigned long)index]
													title:[NSString stringWithFormat:@"@%@", name]
													 tone:TGTableRowToneNormal
												   action:^{}]];
	}
	return rows;
}

- (NSArray *)disabledRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger index = 0; index < self.disabledNames.count; index++) {
		NSString *name = self.disabledNames[index];
		[rows addObject:[TGTableRow linkRowWithIdentifier:[NSString stringWithFormat:@"disabled_%lu", (unsigned long)index]
													title:[NSString stringWithFormat:@"@%@", name]
													 tone:TGTableRowToneNormal
												   action:^{}]];
	}
	return rows;
}

@end

static TGScreenSchemaStubUsernamesSource *TGScreenSchemaUsernamesSource(NSArray *active, NSArray *disabled) {
	TGScreenSchemaStubUsernamesSource *source = [[TGScreenSchemaStubUsernamesSource alloc] init];
	source.activeNames = active;
	source.disabledNames = disabled;
	return source;
}

static TGTableRow *TGScreenSchemaUsernamesRow(TGTableScreen *screen, NSUInteger section, NSUInteger row) {
	return ((TGTableSection *)screen.sections[section]).rows[row];
}

TGTestOutcome TGScreenSchemaAccountUsernamesTestActiveShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGAccountUsernamesScreenBuild(TGScreenSchemaUsernamesSource(@[ @"ada", @"bob" ], @[]));
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Username"], "the usernames screen is titled Username");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 1, "without disabled usernames only the active section is shown");

	TGTableSection *active = screen.sections[0];
	TGTestExpectTrue(&outcome, [active.identifier isEqualToString:@"active"], "the first section is the active section");
	TGTestExpectTrue(&outcome, [active.header isEqualToString:@"Active 2"], "the active header comes from the source");
	TGTestExpectTrue(&outcome, [active.footer isEqualToString:kTGScreenSchemaUsernamesActiveFooter],
		"the active footer is the English text of the original screen");
	TGTestExpectEqualInteger(&outcome, active.rows.count, 2, "each active username is one row");

	TGTableRow *first = TGScreenSchemaUsernamesRow(screen, 0, 0);
	TGTestExpectTrue(&outcome, first.kind == TGTableRowKindLink && [first.identifier isEqualToString:@"active_0"],
		"an active username is a link row");
	TGTestExpectTrue(&outcome, [first.title isEqualToString:@"@ada"], "the row shows the handle with its at sign");
	TGTestExpectTrue(&outcome, first.tone == TGTableRowToneNormal, "the handle is drawn in the title colour");
	return outcome;
}

TGTestOutcome TGScreenSchemaAccountUsernamesTestDisabledSection(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGAccountUsernamesScreenBuild(TGScreenSchemaUsernamesSource(@[ @"ada" ], @[ @"old" ]));
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 2, "disabled usernames add a second section");

	TGTableSection *disabled = screen.sections[1];
	TGTestExpectTrue(&outcome, [disabled.identifier isEqualToString:@"disabled"], "the second section is the disabled section");
	TGTestExpectTrue(&outcome, [disabled.header isEqualToString:@"Disabled 1"], "the disabled header comes from the source");
	TGTestExpectTrue(&outcome, [disabled.footer isEqualToString:kTGScreenSchemaUsernamesDisabledFooter],
		"the disabled footer is the English text of the original screen");
	TGTestExpectTrue(&outcome, [TGScreenSchemaUsernamesRow(screen, 1, 0).title isEqualToString:@"@old"],
		"a disabled username is shown with its at sign");
	return outcome;
}

TGTestOutcome TGScreenSchemaAccountUsernamesTestRowsRun(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGAccountUsernamesScreenBuild(TGScreenSchemaUsernamesSource(@[ @"ada" ], @[ @"old" ]));
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(TGScreenSchemaUsernamesRow(screen, 0, 0)) == TGTableScreenSelectionRun,
		"an active username runs on selection");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(TGScreenSchemaUsernamesRow(screen, 1, 0)) == TGTableScreenSelectionRun,
		"a disabled username runs on selection");
	TGTestExpectTrue(&outcome, TGScreenSchemaUsernamesRow(screen, 0, 0).enabled,
		"an active username row is enabled");
	return outcome;
}
