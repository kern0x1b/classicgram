#import "tg_screen_schema_text_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"
#import "TGTableSlot.h"

@interface TGScreenSchemaTextTestMapData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, assign) double latitude;
@property (nonatomic, readonly, assign) double longitude;

+ (instancetype)dataWithLatitude:(double)latitude longitude:(double)longitude;

@end

@implementation TGScreenSchemaTextTestMapData

+ (instancetype)dataWithLatitude:(double)latitude longitude:(double)longitude {
	TGScreenSchemaTextTestMapData *data = [[self alloc] init];
	data->_latitude = latitude;
	data->_longitude = longitude;
	return data;
}

- (Class)slotCellClass {
	return [self class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGScreenSchemaTextTestMapData class]])
		return NO;
	TGScreenSchemaTextTestMapData *other = (TGScreenSchemaTextTestMapData *)data;
	return self.latitude == other.latitude && self.longitude == other.longitude;
}

@end

static TGTableScreen *TGScreenSchemaTextScreen(NSString *text) {
	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Text" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"fields" header:nil footer:nil];
	[section addRow:[TGTableRow textRowWithIdentifier:@"name" title:@"Name" text:text placeholder:nil
		numeric:NO secure:NO changed:nil]];
	[screen addSection:section];
	return screen;
}

TGTestOutcome TGScreenSchemaTextTestRow(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	__block NSString *received = nil;
	TGTableRow *row = [TGTableRow textRowWithIdentifier:@"name" title:@"Name" text:@"Ann" placeholder:@"Your name"
		numeric:NO secure:NO changed:^(NSString *text) { received = text; }];
	TGTestExpectTrue(&outcome, row.kind == TGTableRowKindText && [row.textValue isEqualToString:@"Ann"]
		&& [row.placeholder isEqualToString:@"Your name"],
		"a text row keeps its text and its placeholder");
	TGTestExpectTrue(&outcome, !row.numericText && !row.secureText && row.action == nil,
		"a text row is a plain keyboard, not secure, and is not an action");
	row.textChanged(@"Bob");
	TGTestExpectTrue(&outcome, [received isEqualToString:@"Bob"], "a text row reports each edit to its change block");

	TGTableRow *pin = [TGTableRow textRowWithIdentifier:@"pin" title:@"PIN" text:nil placeholder:nil
		numeric:YES secure:YES changed:nil];
	TGTestExpectTrue(&outcome, pin.numericText && pin.secureText, "a text row takes a number pad and a secure flag");

	return outcome;
}

TGTestOutcome TGScreenSchemaTextTestChangesWhenTextChanges(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *before = TGScreenSchemaTextScreen(@"Ann");
	TGTableScreen *same = TGScreenSchemaTextScreen(@"Ann");
	TGTableScreen *after = TGScreenSchemaTextScreen(@"Bob");
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, same, &removed, &inserted, &changed)
		&& changed.count == 0, "a text row with the same text is not reloaded");
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, after, &removed, &inserted, &changed)
		&& changed.count == 1, "a text row whose text changed is reloaded in place");

	return outcome;
}

static TGTableScreen *TGScreenSchemaTextChainScreen(BOOL returnsToNext) {
	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Text" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"fields" header:nil footer:nil];
	TGTableRow *row = [TGTableRow textRowWithIdentifier:@"name" title:@"Name" text:@"Ann" placeholder:nil
		numeric:NO secure:NO changed:nil];
	[section addRow:returnsToNext ? [row returningToNext] : row];
	[screen addSection:section];
	return screen;
}

TGTestOutcome TGScreenSchemaTextTestChainingFlags(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *plain = [TGTableRow textRowWithIdentifier:@"name" title:@"Name" text:nil placeholder:nil
		numeric:NO secure:NO changed:nil];
	TGTestExpectTrue(&outcome, !plain.emailText && plain.textLimit == 0 && !plain.returnsToNext
		&& !plain.fillsRow && !plain.focusesOnShow && plain.submitAction == nil,
		"a text row has no email keyboard, limit, return chaining, full width, focus or submit until it asks for them");

	__block BOOL submitted = NO;
	TGTableRow *chained = [[[[[TGTableRow textRowWithIdentifier:@"mail" title:@"Mail" text:nil placeholder:nil
		numeric:NO secure:NO changed:nil] emailKeyboardWhen:YES] limitedToLength:32] returningToNext] fillingRow];
	[chained submittingWith:^{ submitted = YES; }];
	TGTestExpectTrue(&outcome, chained.emailText && chained.textLimit == 32 && chained.returnsToNext
		&& chained.fillsRow, "each text row option sets its own flag");
	chained.submitAction();
	TGTestExpectTrue(&outcome, submitted, "a submit block runs when its text row is submitted");

	return outcome;
}

TGTestOutcome TGScreenSchemaTextTestGuardedFlags(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *code = [[[[TGTableRow textRowWithIdentifier:@"code" title:@"Code" text:nil placeholder:nil
		numeric:NO secure:NO changed:nil] emailKeyboardWhen:YES] disabledWhen:YES] prefixedWith:@"t.me/"];
	TGTestExpectTrue(&outcome, code.emailText && code.disabled && [code.textPrefix isEqualToString:@"t.me/"],
		"a text row takes its email keyboard, disabled state and prefix from its fluent options");

	TGTableRow *switched = [TGTableRow switchRowWithIdentifier:@"notify" title:@"Notify" on:YES changed:nil];
	TGTestExpectTrue(&outcome, !switched.disabled && [[switched disabledWhen:YES] disabled],
		"a switch row is enabled unless its disabled option is set");

	TGTableRow *plain = [[TGTableRow textRowWithIdentifier:@"code" title:@"Code" text:nil placeholder:nil
		numeric:NO secure:NO changed:nil] emailKeyboardWhen:NO];
	TGTestExpectTrue(&outcome, !plain.emailText && !plain.disabled && plain.textPrefix == nil
		&& plain.textSanitizer == TGTableTextSanitizerNone && plain.debounceAction == nil && !plain.exactText,
		"a text row with its flags off has no email keyboard, prefix, sanitizer, debounce or correction change");
	TGTableRow *hint = [[TGTableRow textRowWithIdentifier:@"hint" title:@"Hint" text:nil placeholder:nil
		numeric:NO secure:NO changed:nil] withoutCorrection];
	TGTestExpectTrue(&outcome, hint.exactText, "a text row without correction keeps the flag");

	__block NSInteger fired = 0;
	TGTableRow *debounced = [[TGTableRow textRowWithIdentifier:@"handle" title:@"Handle" text:nil placeholder:nil
		numeric:NO secure:NO changed:nil] debouncedWithDelay:0.4 action:^{ fired++; }];
	TGTestExpectTrue(&outcome, debounced.debounceAction != nil && debounced.debounceDelay == 0.4,
		"a debounced text row keeps its delay and its action");
	debounced.debounceAction();
	TGTestExpectTrue(&outcome, fired == 1, "a debounced text row's action runs when it is called");

	return outcome;
}

TGTestOutcome TGScreenSchemaTextTestSanitizesUsername(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [[TGTableRow sanitizedText:@"ann_Bob-9 !" sanitizer:TGTableTextSanitizerUsername] isEqualToString:@"ann_Bob9"],
		"the username sanitizer keeps letters, digits and underscores and drops the rest");
	TGTestExpectTrue(&outcome, [[TGTableRow sanitizedText:@"a b" sanitizer:TGTableTextSanitizerNone] isEqualToString:@"a b"],
		"no sanitizer leaves the text alone");
	TGTestExpectTrue(&outcome, [[TGTableRow sanitizedText:@"" sanitizer:TGTableTextSanitizerUsername] length] == 0,
		"an empty username stays empty");

	return outcome;
}

TGTestOutcome TGScreenSchemaTextTestSanitizesPhone(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [[TGTableRow sanitizedText:@"+1 (555) 01-2" sanitizer:TGTableTextSanitizerPhone] isEqualToString:@"+1555012"],
		"the phone sanitizer keeps digits and a plus in front, and drops the rest");
	TGTestExpectTrue(&outcome, [[TGTableRow sanitizedText:@"5+5" sanitizer:TGTableTextSanitizerPhone] isEqualToString:@"55"],
		"a plus after the first character is dropped");
	TGTestExpectTrue(&outcome, [[TGTableRow sanitizedText:@"" sanitizer:TGTableTextSanitizerPhone] length] == 0,
		"an empty phone number stays empty");

	return outcome;
}

TGTestOutcome TGScreenSchemaTextTestColumnOptions(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *row = [TGTableRow textRowWithIdentifier:@"phone" title:@"mobile" text:@"" placeholder:@"Phone"
												numeric:NO secure:NO changed:^(NSString *text) {}];
	TGTestExpectTrue(&outcome, !row.titleColumn && !row.removeControl && row.focusAction == nil && row.prefillText == nil,
		"a text row has no title column, minus control, focus action or prefill by default");
	TGTableRow *column = [row withTitleColumn];
	TGTestExpectTrue(&outcome, column == row && row.titleColumn,
		"withTitleColumn sets the title column on the row it returns");
	TGTableRow *removable = [row withRemoveControl];
	TGTestExpectTrue(&outcome, removable.removeControl, "withRemoveControl sets the minus control");
	TGTableRow *prefilled = [row prefilledWith:@"+"];
	TGTestExpectTrue(&outcome, [prefilled.prefillText isEqualToString:@"+"], "prefilledWith keeps the text an empty field starts with");
	TGTableRow *focused = [row focusedWith:^{}];
	TGTestExpectTrue(&outcome, focused.focusAction != nil, "focusedWith keeps the action run when the field begins editing");

	return outcome;
}

TGTestOutcome TGScreenSchemaTextTestComponentRow(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *map = [TGTableRow componentRowWithIdentifier:@"map" height:160
		data:[TGScreenSchemaTextTestMapData dataWithLatitude:55.75 longitude:37.62]];
	TGTestExpectTrue(&outcome, map.kind == TGTableRowKindComponent && [map.componentData isKindOfClass:[TGScreenSchemaTextTestMapData class]]
		&& map.componentHeight == 160 && map.title == nil,
		"a component row keeps its slot data object and its height and has no title");
	TGScreenSchemaTextTestMapData *coordinates = (TGScreenSchemaTextTestMapData *)map.componentData;
	TGTestExpectTrue(&outcome, coordinates.latitude == 55.75 && coordinates.longitude == 37.62,
		"a component row keeps its coordinates");
	TGTestExpectTrue(&outcome, [map.componentData slotCellClass] == [TGScreenSchemaTextTestMapData class],
		"a component row's slot data names the cell class that renders it");

	return outcome;
}

static TGTableScreen *TGScreenSchemaTextFlagScreen(TGTableRow *row) {
	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Text" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"fields" header:nil footer:nil];
	[section addRow:row];
	[screen addSection:section];
	return screen;
}

TGTestOutcome TGScreenSchemaTextTestChangesWhenFlagsChange(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *(^prefixed)(NSString *) = ^TGTableRow *(NSString *prefix) {
		return [[TGTableRow textRowWithIdentifier:@"handle" title:@"Handle" text:@"ann" placeholder:nil
			numeric:NO secure:NO changed:nil] prefixedWith:prefix];
	};
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	TGTableScreen *withPrefix = TGScreenSchemaTextFlagScreen(prefixed(@"t.me/"));
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(withPrefix, TGScreenSchemaTextFlagScreen(prefixed(@"t.me/")),
		&removed, &inserted, &changed) && changed.count == 0, "a text row with the same prefix is not reloaded");
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(withPrefix, TGScreenSchemaTextFlagScreen(prefixed(nil)),
		&removed, &inserted, &changed) && changed.count == 1, "a text row whose prefix went is reloaded in place");

	TGTableRow *(^disabled)(BOOL) = ^TGTableRow *(BOOL off) {
		return [[TGTableRow textRowWithIdentifier:@"code" title:@"Code" text:nil placeholder:nil
			numeric:NO secure:NO changed:nil] disabledWhen:off];
	};
	TGTableScreen *enabledField = TGScreenSchemaTextFlagScreen(disabled(NO));
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(enabledField, TGScreenSchemaTextFlagScreen(disabled(YES)),
		&removed, &inserted, &changed) && changed.count == 1, "a text row that became disabled is reloaded in place");

	TGTableRow *(^located)(double) = ^TGTableRow *(double latitude) {
		return [TGTableRow componentRowWithIdentifier:@"map" height:160
			data:[TGScreenSchemaTextTestMapData dataWithLatitude:latitude longitude:37.62]];
	};
	TGTableScreen *beforeMove = TGScreenSchemaTextFlagScreen(located(55.75));
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(beforeMove, TGScreenSchemaTextFlagScreen(located(55.75)),
		&removed, &inserted, &changed) && changed.count == 0, "a map with the same point is not reloaded");
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(beforeMove, TGScreenSchemaTextFlagScreen(located(56.0)),
		&removed, &inserted, &changed) && changed.count == 1, "a map whose point moved is reloaded in place");

	return outcome;
}

TGTestOutcome TGScreenSchemaTextTestChangesWhenChainingChanges(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *before = TGScreenSchemaTextChainScreen(NO);
	TGTableScreen *same = TGScreenSchemaTextChainScreen(NO);
	TGTableScreen *after = TGScreenSchemaTextChainScreen(YES);
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, same, &removed, &inserted, &changed)
		&& changed.count == 0, "a text row with the same return key is not reloaded");
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, after, &removed, &inserted, &changed)
		&& changed.count == 1, "a text row whose return key changed is reloaded in place");

	return outcome;
}
