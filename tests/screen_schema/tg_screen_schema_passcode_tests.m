#import "tg_screen_schema_passcode_tests.h"
#import <Foundation/Foundation.h>
#import "TGPasscodeScreen.h"
#import "TGPasscodeText.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"

static NSString *const kTGScreenSchemaPasscodeLockFooter = @"When the passcode is on, Telegram asks for it before showing your chats again.";
static NSString *const kTGScreenSchemaPasscodeSecurityFooter = @"Auto-Lock is how long Telegram may stay open in the background before it asks again. A simple passcode is four digits; turn it off to use letters and numbers instead.";

@interface TGScreenSchemaStubPasscodeSource : NSObject <TGPasscodeScreenSource>
@property (nonatomic, assign) BOOL passcodeSet;
@property (nonatomic, assign) BOOL simple;
@property (nonatomic, copy) NSString *autoLockText;
@property (nonatomic, strong) NSMutableArray *calls;
@end

@implementation TGScreenSchemaStubPasscodeSource

- (NSString *)autoLockTitle {
	return self.autoLockText;
}

- (void)changePasscode {
	[self.calls addObject:@"changePasscode"];
}

- (void)chooseAutoLock {
	[self.calls addObject:@"chooseAutoLock"];
}

- (BOOL)isPasscodeSet {
	return self.passcodeSet;
}

- (BOOL)isSimplePasscode {
	return self.simple;
}

- (void)setPasscodeLockOn:(BOOL)on {
	[self.calls addObject:on ? @"setPasscodeLockOn:1" : @"setPasscodeLockOn:0"];
}

- (void)setSimplePasscodeOn:(BOOL)on {
	[self.calls addObject:on ? @"setSimplePasscodeOn:1" : @"setSimplePasscodeOn:0"];
}

@end

static TGScreenSchemaStubPasscodeSource *TGScreenSchemaPasscodeSource(BOOL passcodeSet, BOOL simple) {
	TGScreenSchemaStubPasscodeSource *source = [[TGScreenSchemaStubPasscodeSource alloc] init];
	source.calls = [NSMutableArray array];
	source.passcodeSet = passcodeSet;
	source.simple = simple;
	source.autoLockText = @"If away for 1 min";
	return source;
}

static NSString *TGScreenSchemaPasscodeCalls(TGScreenSchemaStubPasscodeSource *source) {
	return [source.calls componentsJoinedByString:@","];
}

static TGTableRow *TGScreenSchemaPasscodeRow(TGTableScreen *screen, NSUInteger section, NSUInteger row) {
	return ((TGTableSection *)screen.sections[section]).rows[row];
}

TGTestOutcome TGScreenSchemaPasscodeTestLockedShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubPasscodeSource *source = TGScreenSchemaPasscodeSource(NO, NO);
	TGTableScreen *screen = TGPasscodeScreenBuild(source);
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Passcode Lock"], "the passcode screen is titled Passcode Lock");
	TGTestExpectTrue(&outcome, screen.copiedText == nil, "the passcode screen copies nothing");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 1, "a passcode that is not set shows only the lock section");
	TGTestExpectTrue(&outcome, TGTableScreenIndexPathForIdentifier(screen, @"security") == nil,
		"the security section is not on the screen while no passcode is set");

	TGTableSection *lock = screen.sections[0];
	TGTestExpectTrue(&outcome, [lock.identifier isEqualToString:@"lock"], "the first section is the lock section");
	TGTestExpectTrue(&outcome, lock.header == nil, "the lock section has no heading");
	TGTestExpectTrue(&outcome, [lock.footer isEqualToString:kTGScreenSchemaPasscodeLockFooter],
		"the lock footer is the English text of the original screen");
	TGTestExpectEqualInteger(&outcome, lock.rows.count, 1, "the lock section has one switch row");

	TGTableRow *toggle = lock.rows[0];
	TGTestExpectTrue(&outcome, toggle.kind == TGTableRowKindSwitch && [toggle.identifier isEqualToString:@"lock"],
		"the lock row is a switch with the identifier lock");
	TGTestExpectTrue(&outcome, [toggle.title isEqualToString:@"Passcode Lock"], "the lock switch is titled Passcode Lock");
	TGTestExpectTrue(&outcome, !toggle.on, "a passcode that is not set leaves the lock switch off");
	TGTestExpectTrue(&outcome, toggle.enabled, "the lock switch is enabled");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(toggle) == TGTableScreenSelectionNone,
		"the lock switch is changed by its control, not by selection");

	TGTestExpectTrue(&outcome, TGTableScreenChangedIndexPaths(screen, TGPasscodeScreenBuild(source)) != nil,
		"a rebuild with the same shape keeps the section list comparable");
	return outcome;
}

TGTestOutcome TGScreenSchemaPasscodeTestUnlockedShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubPasscodeSource *source = TGScreenSchemaPasscodeSource(YES, YES);
	TGTableScreen *screen = TGPasscodeScreenBuild(source);
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 2, "a passcode that is set shows the lock and security sections");

	TGTableSection *security = screen.sections[1];
	TGTestExpectTrue(&outcome, [security.identifier isEqualToString:@"security"], "the second section is the security section");
	TGTestExpectTrue(&outcome, security.header == nil, "the security section has no heading");
	TGTestExpectTrue(&outcome, [security.footer isEqualToString:kTGScreenSchemaPasscodeSecurityFooter],
		"the security footer is the English text of the original screen");
	TGTestExpectEqualInteger(&outcome, security.rows.count, 3, "the security section has Auto-Lock, Simple Passcode and Change Passcode");

	TGTableRow *autoLock = TGScreenSchemaPasscodeRow(screen, 1, 0);
	TGTestExpectTrue(&outcome, autoLock.kind == TGTableRowKindDisclosure && [autoLock.identifier isEqualToString:@"auto_lock"],
		"Auto-Lock is a disclosure row");
	TGTestExpectTrue(&outcome, [autoLock.title isEqualToString:@"Auto-Lock"], "the disclosure row is titled Auto-Lock");
	TGTestExpectTrue(&outcome, [autoLock.detail isEqualToString:@"If away for 1 min"], "the disclosure row shows the auto-lock title of the source");
	TGTestExpectTrue(&outcome, TGTableRowHasDisclosure(autoLock.kind), "the disclosure row shows the chevron");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(autoLock) == TGTableScreenSelectionRun, "the disclosure row runs on selection");
	TGTestExpectTrue(&outcome, autoLock.enabled, "the disclosure row is enabled");

	TGTableRow *simple = TGScreenSchemaPasscodeRow(screen, 1, 1);
	TGTestExpectTrue(&outcome, simple.kind == TGTableRowKindSwitch && [simple.identifier isEqualToString:@"simple"],
		"Simple Passcode is a switch row");
	TGTestExpectTrue(&outcome, [simple.title isEqualToString:@"Simple Passcode"], "the simple switch is titled Simple Passcode");
	TGTestExpectTrue(&outcome, simple.on, "a simple passcode leaves the simple switch on");
	TGTestExpectTrue(&outcome, simple.enabled, "the simple switch is enabled");

	TGTableRow *change = TGScreenSchemaPasscodeRow(screen, 1, 2);
	TGTestExpectTrue(&outcome, change.kind == TGTableRowKindLink && [change.identifier isEqualToString:@"change"],
		"Change Passcode is a link row");
	TGTestExpectTrue(&outcome, [change.title isEqualToString:@"Change Passcode"], "the link row is titled Change Passcode");
	TGTestExpectTrue(&outcome, change.tone == TGTableRowToneAccent, "the link row is drawn in the action colour");
	TGTestExpectTrue(&outcome, !TGTableRowIsPlate(change.kind), "Change Passcode is text, not a plate");
	TGTestExpectTrue(&outcome, change.detail == nil && !change.copyable, "the link row carries no value and copies nothing");
	TGTestExpectEqualDouble(&outcome, TGTableScreenRowHeight(change.kind, 45, 44), 44, 0.0001, "the link row is 44 points");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(change) == TGTableScreenSelectionRun, "the link row runs on selection");
	TGTestExpectTrue(&outcome, change.enabled, "the link row is enabled");

	return outcome;
}

TGTestOutcome TGScreenSchemaPasscodeTestRowRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubPasscodeSource *source = TGScreenSchemaPasscodeSource(YES, NO);
	TGTableScreen *screen = TGPasscodeScreenBuild(source);
	TGTestExpectTrue(&outcome, !TGScreenSchemaPasscodeRow(screen, 1, 1).on, "a four-character passcode leaves the simple switch off");

	TGScreenSchemaPasscodeRow(screen, 1, 0).action();
	TGTestExpectTrue(&outcome, [TGScreenSchemaPasscodeCalls(source) isEqualToString:@"chooseAutoLock"],
		"selecting Auto-Lock calls chooseAutoLock and nothing else");

	TGScreenSchemaPasscodeRow(screen, 1, 2).action();
	TGTestExpectTrue(&outcome, [TGScreenSchemaPasscodeCalls(source) isEqualToString:@"chooseAutoLock,changePasscode"],
		"selecting Change Passcode calls changePasscode");

	TGScreenSchemaPasscodeRow(screen, 1, 1).switchChanged(YES);
	TGScreenSchemaPasscodeRow(screen, 1, 1).switchChanged(NO);
	TGTestExpectTrue(&outcome, [TGScreenSchemaPasscodeCalls(source) isEqualToString:@"chooseAutoLock,changePasscode,setSimplePasscodeOn:1,setSimplePasscodeOn:0"],
		"toggling Simple Passcode hands the new state to setSimplePasscodeOn:");

	TGScreenSchemaPasscodeRow(screen, 0, 0).switchChanged(NO);
	TGTestExpectTrue(&outcome, [TGScreenSchemaPasscodeCalls(source) hasSuffix:@"setPasscodeLockOn:0"],
		"toggling Passcode Lock off hands NO to setPasscodeLockOn:");
	return outcome;
}

TGTestOutcome TGScreenSchemaPasscodeTestRedrawKeepsSwitchesHonest(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *changed = TGTableScreenChangedIndexPaths(TGPasscodeScreenBuild(TGScreenSchemaPasscodeSource(YES, YES)),
		TGPasscodeScreenBuild(TGScreenSchemaPasscodeSource(YES, YES)));
	TGTestExpectEqualInteger(&outcome, changed.count, 2,
		"a rebuild of an unchanged passcode screen redraws its two switches and nothing else");
	TGTestExpectTrue(&outcome, changed.count == 2 && [changed[0] indexAtPosition:0] == 0 && [changed[0] indexAtPosition:1] == 0,
		"the lock switch is the first path a rebuild redraws");
	TGTestExpectTrue(&outcome, changed.count == 2 && [changed[1] indexAtPosition:0] == 1 && [changed[1] indexAtPosition:1] == 1,
		"the simple switch is the second path a rebuild redraws");

	TGTestExpectTrue(&outcome, TGTableScreenChangedIndexPaths(TGPasscodeScreenBuild(TGScreenSchemaPasscodeSource(NO, NO)),
		TGPasscodeScreenBuild(TGScreenSchemaPasscodeSource(YES, YES))) == nil,
		"setting a passcode changes the shape of the screen, so the whole table is drawn again");
	return outcome;
}

TGTestOutcome TGScreenSchemaPasscodeTestAutoLockOptionsAndTitles(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *options = TGPasscodeAutoLockOptions();
	TGTestExpectEqualInteger(&outcome, options.count, 5, "auto-lock offers five intervals");
	TGTestExpectTrue(&outcome, [options[0] integerValue] == 0 && [options[1] integerValue] == 60
		&& [options[2] integerValue] == 300 && [options[3] integerValue] == 3600 && [options[4] integerValue] == 18000,
		"auto-lock offers immediately, 1 minute, 5 minutes, 1 hour and 5 hours, in seconds");

	TGTestExpectTrue(&outcome, [TGPasscodeAutoLockTitle(0) isEqualToString:@"Immediately"], "zero seconds is Immediately");
	TGTestExpectTrue(&outcome, [TGPasscodeAutoLockTitle(-5) isEqualToString:@"Immediately"], "a negative interval is Immediately");
	TGTestExpectTrue(&outcome, [TGPasscodeAutoLockTitle(60) isEqualToString:@"If away for 1 min"], "one minute has its own title");
	TGTestExpectTrue(&outcome, [TGPasscodeAutoLockTitle(300) isEqualToString:@"If away for 5 min"], "five minutes has its own title");
	TGTestExpectTrue(&outcome, [TGPasscodeAutoLockTitle(3600) isEqualToString:@"If away for 1 hour"], "one hour has its own title");
	TGTestExpectTrue(&outcome, [TGPasscodeAutoLockTitle(18000) isEqualToString:@"If away for 5 hours"], "five hours has its own title");
	TGTestExpectTrue(&outcome, [TGPasscodeAutoLockTitle(120) isEqualToString:@"in 2 minutes"], "an interval under an hour is counted in minutes");
	TGTestExpectTrue(&outcome, [TGPasscodeAutoLockTitle(1800) isEqualToString:@"in 30 minutes"], "half an hour is 30 minutes");
	TGTestExpectTrue(&outcome, [TGPasscodeAutoLockTitle(7200) isEqualToString:@"in 2 hours"], "an interval over an hour is counted in hours");

	TGTestExpectTrue(&outcome, [TGPasscodeAutoLockPickerTitle(60, 60) isEqualToString:@"If away for 1 min ✓"],
		"the current interval is marked with a check");
	TGTestExpectTrue(&outcome, [TGPasscodeAutoLockPickerTitle(300, 60) isEqualToString:@"If away for 5 min"],
		"an interval that is not current is not marked");
	return outcome;
}

TGTestOutcome TGScreenSchemaPasscodeTestFidelity(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGPasscodeScreenBuild(TGScreenSchemaPasscodeSource(YES, YES));
	TGTestExpectTrue(&outcome, screen.fidelity.separator == TGTableSeparatorSystem && screen.fidelity.alignment == TGTableAlignmentLeading
		&& screen.fidelity.linkHighlight == TGTableLinkHighlightWhite && screen.fidelity.appear == TGTableAppearReload,
		"the passcode screen states its original fidelity: plain separator, leading text, white change link, reloaded on appear");
	TGTestExpectTrue(&outcome, TGTableScreenAlignsTextLeading(screen, TGTableRowKindSwitch) && !TGTableScreenAlignsTextLeading(screen, TGTableRowKindDestructiveAction),
		"the passcode switches are aligned leading and its plates are not");
	TGTestExpectTrue(&outcome, TGTableScreenHighlightsLinkWhite(screen, TGTableRowKindLink),
		"the passcode change link highlights white");

	return outcome;
}

TGTestOutcome TGScreenSchemaPasscodeTestSetupRefusals(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGPasscodeTextIsDigits(@"1234"), "four digits are digits");
	TGTestExpectTrue(&outcome, !TGPasscodeTextIsDigits(@"12a4"), "a letter is not a digit");

	NSString *simpleRefusal = @"A simple passcode is exactly four digits.";
	TGTestExpectTrue(&outcome, [TGPasscodeSetupRefusal(@"123", YES) isEqualToString:simpleRefusal], "a simple passcode of three digits is refused");
	TGTestExpectTrue(&outcome, [TGPasscodeSetupRefusal(@"12a4", YES) isEqualToString:simpleRefusal], "a simple passcode with a letter is refused");
	TGTestExpectTrue(&outcome, [TGPasscodeSetupRefusal(@"12345", YES) isEqualToString:simpleRefusal], "a simple passcode of five digits is refused");
	TGTestExpectTrue(&outcome, TGPasscodeSetupRefusal(@"1234", YES) == nil, "a simple passcode of four digits is accepted");

	NSString *complexRefusal = @"Please enter at least four characters.";
	TGTestExpectTrue(&outcome, [TGPasscodeSetupRefusal(@"abc", NO) isEqualToString:complexRefusal], "a passcode under four characters is refused");
	TGTestExpectTrue(&outcome, TGPasscodeSetupRefusal(@"abcd", NO) == nil, "a passcode of four characters is accepted");
	TGTestExpectTrue(&outcome, TGPasscodeSetupRefusal(@"ab12", NO) == nil, "a complex passcode may mix letters and digits");
	return outcome;
}
