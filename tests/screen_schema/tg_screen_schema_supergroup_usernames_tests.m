#import "tg_screen_schema_supergroup_usernames_tests.h"
#import <Foundation/Foundation.h>
#import "TGSupergroupUsernamesScreen.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"

static NSString *const kTGScreenSchemaSupergroupUsernamesActiveFooter = @"The first username is shown as the primary. Tap a username to move it to the top or turn it off. The public link username cannot be turned off.";
static NSString *const kTGScreenSchemaSupergroupUsernamesDisabledFooter = @"Tap a username to turn it back on.";

@interface TGScreenSchemaStubSupergroupUsernamesSource : NSObject <TGSupergroupUsernamesScreenSource>
@property (nonatomic, strong) NSArray *activeNames;
@property (nonatomic, strong) NSArray *disabledNames;
@property (nonatomic, copy) NSString *editableName;
@end

@implementation TGScreenSchemaStubSupergroupUsernamesSource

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
		TGTableRow *row = [TGTableRow linkRowWithIdentifier:[NSString stringWithFormat:@"active_%lu", (unsigned long)index]
													  title:[NSString stringWithFormat:@"@%@", name]
													   tone:TGTableRowToneNormal
													 action:^{}];
		if ([name isEqualToString:self.editableName])
			row.detail = @"Public Link";
		[rows addObject:row];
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

static TGScreenSchemaStubSupergroupUsernamesSource *TGScreenSchemaSupergroupUsernamesSource(NSArray *active, NSArray *disabled, NSString *editable) {
	TGScreenSchemaStubSupergroupUsernamesSource *source = [[TGScreenSchemaStubSupergroupUsernamesSource alloc] init];
	source.activeNames = active;
	source.disabledNames = disabled;
	source.editableName = editable;
	return source;
}

static TGTableRow *TGScreenSchemaSupergroupUsernamesRow(TGTableScreen *screen, NSUInteger section, NSUInteger row) {
	return ((TGTableSection *)screen.sections[section]).rows[row];
}

TGTestOutcome TGScreenSchemaSupergroupUsernamesTestActiveShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGSupergroupUsernamesScreenBuild(TGScreenSchemaSupergroupUsernamesSource(@[ @"ada", @"bob" ], @[], @"ada"));
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Username"], "the usernames screen is titled Username");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 1, "without disabled usernames only the active section is shown");

	TGTableSection *active = screen.sections[0];
	TGTestExpectTrue(&outcome, [active.identifier isEqualToString:@"active"], "the first section is the active section");
	TGTestExpectTrue(&outcome, [active.header isEqualToString:@"Active 2"], "the active header comes from the source");
	TGTestExpectTrue(&outcome, [active.footer isEqualToString:kTGScreenSchemaSupergroupUsernamesActiveFooter],
		"the active footer is the English text of the original supergroup screen");
	TGTestExpectEqualInteger(&outcome, active.rows.count, 2, "each active username is one row");

	TGTableRow *editable = TGScreenSchemaSupergroupUsernamesRow(screen, 0, 0);
	TGTestExpectTrue(&outcome, editable.kind == TGTableRowKindLink && [editable.identifier isEqualToString:@"active_0"],
		"an active username is a link row");
	TGTestExpectTrue(&outcome, [editable.title isEqualToString:@"@ada"], "the row shows the handle with its at sign");
	TGTestExpectTrue(&outcome, editable.tone == TGTableRowToneNormal, "the handle is drawn in the title colour");
	TGTestExpectTrue(&outcome, [editable.detail isEqualToString:@"Public Link"],
		"the editable username keeps the Public Link badge as its detail");

	TGTestExpectTrue(&outcome, TGScreenSchemaSupergroupUsernamesRow(screen, 0, 1).detail == nil,
		"a username that is not the editable one has no detail");
	return outcome;
}

TGTestOutcome TGScreenSchemaSupergroupUsernamesTestDisabledSection(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGSupergroupUsernamesScreenBuild(TGScreenSchemaSupergroupUsernamesSource(@[ @"ada" ], @[ @"old" ], @"ada"));
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 2, "disabled usernames add a second section");

	TGTableSection *disabled = screen.sections[1];
	TGTestExpectTrue(&outcome, [disabled.identifier isEqualToString:@"disabled"], "the second section is the disabled section");
	TGTestExpectTrue(&outcome, [disabled.header isEqualToString:@"Disabled 1"], "the disabled header comes from the source");
	TGTestExpectTrue(&outcome, [disabled.footer isEqualToString:kTGScreenSchemaSupergroupUsernamesDisabledFooter],
		"the disabled footer is the English text of the original screen");
	TGTestExpectTrue(&outcome, [TGScreenSchemaSupergroupUsernamesRow(screen, 1, 0).title isEqualToString:@"@old"],
		"a disabled username is shown with its at sign");
	return outcome;
}

TGTestOutcome TGScreenSchemaSupergroupUsernamesTestRowsRun(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGSupergroupUsernamesScreenBuild(TGScreenSchemaSupergroupUsernamesSource(@[ @"ada" ], @[ @"old" ], @"ada"));
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(TGScreenSchemaSupergroupUsernamesRow(screen, 0, 0)) == TGTableScreenSelectionRun,
		"an active username runs on selection");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(TGScreenSchemaSupergroupUsernamesRow(screen, 1, 0)) == TGTableScreenSelectionRun,
		"a disabled username runs on selection");
	TGTestExpectTrue(&outcome, TGScreenSchemaSupergroupUsernamesRow(screen, 0, 0).enabled,
		"an active username row is enabled");
	return outcome;
}
