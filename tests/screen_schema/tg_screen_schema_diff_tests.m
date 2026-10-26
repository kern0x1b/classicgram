#import "tg_screen_schema_diff_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"

static TGTableScreen *TGScreenSchemaDiffScreen(NSString *header, NSArray *identifiers, NSArray *details) {
	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Diff" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"messages" header:header footer:nil];
	for (NSUInteger index = 0; index < identifiers.count; index++) {
		[section addRow:[TGTableRow valueRowWithIdentifier:identifiers[index] title:identifiers[index]
			detail:details[index] copyable:NO]];
	}
	[screen addSection:section];
	return screen;
}

static NSIndexPath *TGScreenSchemaDiffPath(NSUInteger section, NSUInteger row) {
	NSUInteger indexes[2] = {section, row};
	return [NSIndexPath indexPathWithIndexes:indexes length:2];
}

TGTestOutcome TGScreenSchemaDiffTestInsertsAndDeletes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *before = TGScreenSchemaDiffScreen(nil, @[ @"a", @"b", @"c" ], @[ @"1", @"2", @"3" ]);
	TGTableScreen *after = TGScreenSchemaDiffScreen(nil, @[ @"a", @"c", @"d" ], @[ @"1", @"3", @"4" ]);
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, after, &removed, &inserted, &changed),
		"a row added and a row removed in one section is a diff, not a reload");
	TGTestExpectEqualInteger(&outcome, removed.count, 1, "the row with the identifier b is removed");
	TGTestExpectTrue(&outcome, [removed.firstObject isEqual:TGScreenSchemaDiffPath(0, 1)],
		"the removed row is at its old index");
	TGTestExpectEqualInteger(&outcome, inserted.count, 1, "the row with the identifier d is inserted");
	TGTestExpectTrue(&outcome, [inserted.firstObject isEqual:TGScreenSchemaDiffPath(0, 2)],
		"the inserted row is at its new index");
	TGTestExpectEqualInteger(&outcome, changed.count, 0, "the kept rows a and c keep their content and are not reloaded");

	TGTableScreen *grown = TGScreenSchemaDiffScreen(nil, @[ @"a", @"b" ], @[ @"1", @"2" ]);
	TGTableScreen *shrunk = TGScreenSchemaDiffScreen(nil, @[ @"a" ], @[ @"1" ]);
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(grown, shrunk, &removed, &inserted, &changed)
		&& removed.count == 1 && inserted.count == 0, "a row removed from the end is one deletion");
	TGTestExpectTrue(&outcome, TGTableScreenChangedIndexPaths(before, after) == nil,
		"the in-place query still refuses a screen whose rows were inserted or removed");

	return outcome;
}

TGTestOutcome TGScreenSchemaDiffTestChangesKeepRows(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *before = TGScreenSchemaDiffScreen(nil, @[ @"a", @"b" ], @[ @"1", @"2" ]);
	TGTableScreen *after = TGScreenSchemaDiffScreen(nil, @[ @"a", @"b" ], @[ @"1", @"9" ]);
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, after, &removed, &inserted, &changed),
		"a changed detail is a diff");
	TGTestExpectEqualInteger(&outcome, removed.count + inserted.count, 0, "a changed detail inserts and removes nothing");
	TGTestExpectTrue(&outcome, changed.count == 1 && [changed.firstObject isEqual:TGScreenSchemaDiffPath(0, 1)],
		"only the row whose detail changed is reloaded, at its new index");

	TGTableScreen *same = TGScreenSchemaDiffScreen(nil, @[ @"a", @"b" ], @[ @"1", @"2" ]);
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, same, &removed, &inserted, &changed)
		&& changed.count == 0, "an unchanged screen has no rows to reload");

	return outcome;
}

TGTestOutcome TGScreenSchemaDiffTestRefusesStructure(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	TGTableScreen *base = TGScreenSchemaDiffScreen(nil, @[ @"a", @"b" ], @[ @"1", @"2" ]);
	TGTableScreen *moved = TGScreenSchemaDiffScreen(nil, @[ @"b", @"a" ], @[ @"2", @"1" ]);
	TGTestExpectTrue(&outcome, !TGTableScreenRowChanges(base, moved, &removed, &inserted, &changed),
		"a reordered section is reloaded, not animated");
	TGTableScreen *headed = TGScreenSchemaDiffScreen(@"Header", @[ @"a", @"b" ], @[ @"1", @"2" ]);
	TGTestExpectTrue(&outcome, !TGTableScreenRowChanges(base, headed, &removed, &inserted, &changed),
		"a changed section header is reloaded, not animated");
	TGTableScreen *empty = [TGTableScreen screenWithTitle:@"Diff" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTestExpectTrue(&outcome, !TGTableScreenRowChanges(base, empty, &removed, &inserted, &changed),
		"a section that disappears is reloaded, not animated");
	TGTestExpectTrue(&outcome, !TGTableScreenRowChanges(nil, base, &removed, &inserted, &changed),
		"a screen with nothing before it is reloaded");

	return outcome;
}
