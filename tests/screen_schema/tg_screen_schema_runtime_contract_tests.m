#import "tg_screen_schema_runtime_contract_tests.h"
#import <UIKit/UIKit.h>
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "tg_test_row_image_source.h"

static TGTableScreen *TGScreenSchemaRuntimeTestScreen(void) {
	return [TGTableScreen screenWithTitle:@"Title" copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearReload, 8, 1, 44)];
}

TGTestOutcome TGScreenSchemaRuntimeTestBackgroundDefaultsToNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaRuntimeTestScreen();
	TGTestExpectTrue(&outcome, screen.background == nil, "a screen has no background unless its spec sets one");
	UIColor *fallback = [UIColor whiteColor];
	TGTestExpectTrue(&outcome, TGTableScreenBackgroundColour(screen, fallback) == fallback,
		"without a background the table keeps the style's colour");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestBackgroundReplacesTheFallback(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaRuntimeTestScreen();
	screen.background = [UIColor clearColor];
	UIColor *fallback = [UIColor whiteColor];
	TGTestExpectTrue(&outcome, TGTableScreenBackgroundColour(screen, fallback) == [UIColor clearColor],
		"a clear background replaces the style's colour on the table");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestEmbeddedChildIsDetected(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	UIViewController *root = [[UIViewController alloc] init];
	UIViewController *child = [[UIViewController alloc] init];
	TGTestExpectTrue(&outcome, !TGTableScreenIsEmbedded(root), "a controller with no parent is not embedded");
	[root addChildViewController:child];
	TGTestExpectTrue(&outcome, TGTableScreenIsEmbedded(child), "a controller added as a child is embedded");

	UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:root];
	UIViewController *pushed = [[UIViewController alloc] init];
	[navigation pushViewController:pushed animated:NO];
	TGTestExpectTrue(&outcome, !TGTableScreenIsEmbedded(pushed), "a controller pushed onto a navigation stack is not embedded");

	UIViewController *inside = [[UIViewController alloc] init];
	[pushed addChildViewController:inside];
	TGTestExpectTrue(&outcome, TGTableScreenIsEmbedded(inside), "a child of a pushed controller is embedded");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestGroupedInsetFromCellOrigin(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTableScreenGroupedInset(10, 300, 320) == 10, "a cell placed past the table edge gives its origin as the inset");
	TGTestExpectTrue(&outcome, TGTableScreenGroupedInset(0, 300, 320) == 9, "a cell at the edge gives the centred inset less one point");
	TGTestExpectTrue(&outcome, TGTableScreenGroupedInset(0, 0, 320) < 0, "a cell with no content width gives no inset yet");
	TGTestExpectTrue(&outcome, TGTableScreenGroupedInset(10, 300, 0) < 0, "a table with no width gives no inset yet");
	return outcome;
}

@interface TGScreenSchemaRuntimeFitSource : NSObject <TGTableRowImageSource>
@end

@implementation TGScreenSchemaRuntimeFitSource

- (UIImage *)rowImageForTitle:(NSString *)title {
	return nil;
}

- (CGFloat)rowImageHeight {
	return 44;
}

- (CGFloat)rowImageCornerRadius {
	return 0;
}

- (UIViewContentMode)rowImageContentMode {
	return UIViewContentModeScaleAspectFit;
}

@end

@interface TGScreenSchemaRuntimeAvatarSource : NSObject <TGTableRowImageSource>
@end

@implementation TGScreenSchemaRuntimeAvatarSource

- (UIImage *)rowImageForTitle:(NSString *)title {
	return nil;
}

- (CGFloat)rowImageHeight {
	return 44;
}

- (CGFloat)rowImageCornerRadius {
	return 22;
}

@end

TGTestOutcome TGScreenSchemaRuntimeTestImageSourceContentMode(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTableRowImageContentModeFor([[TGScreenSchemaRuntimeFitSource alloc] init]) == UIViewContentModeScaleAspectFit,
		"a source that states a content mode shows its thumbnail that way");
	TGTestExpectTrue(&outcome, TGTableRowImageContentModeFor([[TGScreenSchemaRuntimeAvatarSource alloc] init]) == UIViewContentModeScaleAspectFill,
		"a source that states none keeps the aspect fill of avatars");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestGroupedInsetMeasurement(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTableScreenMeasuresGroupedInset(TGTableStyleGrouped, 320, 0), "a grouped table measures its inset when its width is first known");
	TGTestExpectTrue(&outcome, !TGTableScreenMeasuresGroupedInset(TGTableStyleGrouped, 320, 320), "a steady width does not measure again");
	TGTestExpectTrue(&outcome, TGTableScreenMeasuresGroupedInset(TGTableStyleGrouped, 480, 320), "a changed width measures again");
	TGTestExpectTrue(&outcome, !TGTableScreenMeasuresGroupedInset(TGTableStyleGrouped, 0, 0), "a table with no width does not measure");
	TGTestExpectTrue(&outcome, !TGTableScreenMeasuresGroupedInset(TGTableStylePlain, 320, 0), "a plain table has no grouped inset to measure");
	TGTestExpectTrue(&outcome, TGTableScreenInsetChanged(10, 0), "a first inset is a change");
	TGTestExpectTrue(&outcome, !TGTableScreenInsetChanged(10, 10), "the same inset is not a change, so the screen is not rebuilt");
	TGTestExpectTrue(&outcome, !TGTableScreenInsetChanged(-1, 10), "an unmeasured inset is never a change");
	return outcome;
}

@interface TGScreenSchemaRuntimeCancellingSource : TGTestRowImageSource
@end

@implementation TGScreenSchemaRuntimeCancellingSource

- (void)rowImageDidEndDisplaying {
}

@end

TGTestOutcome TGScreenSchemaRuntimeTestImageCancelOnlyWhenStated(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTableScreenShouldCancelImage([[TGScreenSchemaRuntimeCancellingSource alloc] init]), "a source that stops loading on display end is asked to cancel");
	TGTestExpectTrue(&outcome, !TGTableScreenShouldCancelImage([TGTestRowImageSource sourceWithIdentifier:1]), "a source without the hook is not asked");
	TGTestExpectTrue(&outcome, !TGTableScreenShouldCancelImage(nil), "a row with no image source asks nothing");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestRowsWithImages(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *plain = [TGTableRow valueRowWithIdentifier:@"plain" title:@"Plain" detail:nil copyable:NO];
	TGTableRow *avatared = [[TGTableRow valueRowWithIdentifier:@"avatared" title:@"Avatared" detail:nil copyable:NO] withImageSource:[TGTestRowImageSource sourceWithIdentifier:1]];
	NSArray *withImages = TGTableScreenRowsWithImages(@[plain, avatared]);
	TGTestExpectTrue(&outcome, withImages.count == 1 && withImages[0] == avatared, "only rows with an image source are prefetched");
	TGTestExpectTrue(&outcome, TGTableScreenRowsWithImages(@[plain]).count == 0, "a list with no image rows prefetches nothing");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestEditingEnded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, UGTableScreenEditingEnded(YES, NO), "leaving edit mode ends editing");
	TGTestExpectTrue(&outcome, !UGTableScreenEditingEnded(NO, NO), "a table that was not editing does not end editing");
	TGTestExpectTrue(&outcome, !UGTableScreenEditingEnded(YES, YES), "staying in edit mode does not end editing");
	TGTestExpectTrue(&outcome, !UGTableScreenEditingEnded(NO, YES), "entering edit mode does not end editing");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestSectionIndexForIdentifier(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaRuntimeTestTextScreen();
	TGTestExpectTrue(&outcome, TGTableScreenSectionIndexForIdentifier(screen, @"second") == 1, "a section identifier selects its section");
	TGTestExpectTrue(&outcome, TGTableScreenSectionIndexForIdentifier(screen, @"missing") == -1, "an unknown section identifier selects nothing");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestFooterFollowsItsText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTableScreenFooterHeight(@"", 20, 8) == 8, "an empty footer text shows no footer, only the untitled spacing");
	TGTestExpectTrue(&outcome, TGTableScreenFooterHeight(nil, 20, 8) == 8, "a footer with no text shows no footer");
	TGTestExpectTrue(&outcome, TGTableScreenFooterHeight(@"Name is taken", 20, 8) == 20, "a footer with text takes its measured height");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestEditingChanged(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTableScreenEditingChanged(NO, YES), "starting to edit rebuilds the screen");
	TGTestExpectTrue(&outcome, TGTableScreenEditingChanged(YES, NO), "ending the edit rebuilds the screen");
	TGTestExpectTrue(&outcome, !TGTableScreenEditingChanged(YES, YES), "a set that stays in edit mode does not rebuild");
	TGTestExpectTrue(&outcome, !TGTableScreenEditingChanged(NO, NO), "a set that stays out of edit mode does not rebuild");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestTrailingSeparators(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTableScreenHidesTrailingSeparators(TGTableStylePlain, 0), "a plain table without a footer gets an empty footer that hides the separators after its last row");
	TGTestExpectTrue(&outcome, !TGTableScreenHidesTrailingSeparators(TGTableStyleGrouped, 0), "a grouped table does not need the empty footer");
	TGTestExpectTrue(&outcome, !TGTableScreenHidesTrailingSeparators(TGTableStylePlain, 20), "a plain table with a footer height keeps its footer");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestFooterTone(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTableScreenFooterTone(NO, NO) == TGTableFooterToneNeutral, "a footer that is neither positive nor negative is neutral");
	TGTestExpectTrue(&outcome, TGTableScreenFooterTone(YES, NO) == TGTableFooterTonePositive, "a positive footer is positive");
	TGTestExpectTrue(&outcome, TGTableScreenFooterTone(NO, YES) == TGTableFooterToneNegative, "a negative footer is negative, as a form error");
	TGTestExpectTrue(&outcome, TGTableScreenFooterTone(YES, YES) == TGTableFooterToneNegative, "a footer that is both takes the negative tone");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestWidthChanged(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTableScreenWidthChanged(320, 0), "a table whose width is first known has changed");
	TGTestExpectTrue(&outcome, !TGTableScreenWidthChanged(320, 320), "a steady width does not rebuild the screen");
	TGTestExpectTrue(&outcome, TGTableScreenWidthChanged(480, 320), "a rotated width rebuilds the screen");
	TGTestExpectTrue(&outcome, !TGTableScreenWidthChanged(0, 320), "a table with no width does not rebuild the screen");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestTextAreaHeight(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTableScreenTextAreaHeight(20, 44, 150) == 44, "a short text area keeps the minimum height");
	TGTestExpectTrue(&outcome, TGTableScreenTextAreaHeight(90, 44, 150) == 90, "a text area grows with its text");
	TGTestExpectTrue(&outcome, TGTableScreenTextAreaHeight(400, 44, 150) == 150, "a long text area stops growing at the maximum and scrolls");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestLoadFailure(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTableScreenShowsLoadFailure(YES, NO, NO), "a failed load with no rows shows the failure state");
	TGTestExpectTrue(&outcome, !TGTableScreenShowsLoadFailure(YES, YES, NO), "a failed load keeps its rows and shows no failure state");
	TGTestExpectTrue(&outcome, !TGTableScreenShowsLoadFailure(YES, NO, YES), "a load that is running again shows no failure state");
	TGTestExpectTrue(&outcome, !TGTableScreenShowsLoadFailure(NO, NO, NO), "a screen that has not failed shows no failure state");
	return outcome;
}

static TGTableRow *TGScreenSchemaRuntimeTestTextRow(NSString *identifier, BOOL focuses) {
	TGTableRow *row = [TGTableRow textRowWithIdentifier:identifier title:identifier text:nil placeholder:nil numeric:NO secure:NO changed:nil];
	row.focusesOnShow = focuses;
	return row;
}

static TGTableScreen *TGScreenSchemaRuntimeTestTextScreen(void) {
	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Pure" copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearReload, 8, 1, 44)];
	TGTableSection *first = [TGTableSection sectionWithIdentifier:@"first" header:nil footer:nil];
	[first addRow:[TGTableRow valueRowWithIdentifier:@"value" title:@"Value" detail:nil copyable:NO]];
	[first addRow:TGScreenSchemaRuntimeTestTextRow(@"one", NO)];
	[first addRow:TGScreenSchemaRuntimeTestTextRow(@"two", YES)];
	TGTableSection *second = [TGTableSection sectionWithIdentifier:@"second" header:nil footer:nil];
	[second addRow:TGScreenSchemaRuntimeTestTextRow(@"three", NO)];
	[screen addSection:first];
	[screen addSection:second];
	return screen;
}

TGTestOutcome TGScreenSchemaRuntimeTestSectionIndexAndFocus(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaRuntimeTestTextScreen();
	TGTestExpectTrue(&outcome, TGTableScreenSectionIndexForTitle(screen, @"second") == 1, "a section title selects the section with that identifier");
	TGTestExpectTrue(&outcome, TGTableScreenSectionIndexForTitle(screen, @"missing") == 0, "an unknown title falls back to the first section");
	NSIndexPath *focus = TGTableScreenFocusIndexPath(screen);
	TGTestExpectTrue(&outcome, focus.section == 0 && focus.row == 2, "the focused row is the one marked to focus on show");
	TGTableScreen *plain = [TGTableScreen screenWithTitle:@"Plain" copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearReload, 8, 1, 44)];
	TGTestExpectTrue(&outcome, TGTableScreenFocusIndexPath(plain) == nil, "no row to focus gives no path");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestTextRowsAndLimits(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaRuntimeTestTextScreen();
	NSIndexPath *next = TGTableScreenTextRowAfter(screen, [NSIndexPath indexPathForRow:0 inSection:0]);
	TGTestExpectTrue(&outcome, next.section == 0 && next.row == 1, "the next text row after a value row is the first text row");
	NSIndexPath *across = TGTableScreenTextRowAfter(screen, [NSIndexPath indexPathForRow:2 inSection:0]);
	TGTestExpectTrue(&outcome, across.section == 1 && across.row == 0, "the next text row continues into the following section");
	TGTestExpectTrue(&outcome, TGTableScreenTextRowAfter(screen, [NSIndexPath indexPathForRow:0 inSection:1]) == nil, "no text row after the last one gives none");
	TGTestExpectTrue(&outcome, TGTableScreenTextRowAfter(screen, nil) == nil, "no starting row gives none");
	TGTestExpectTrue(&outcome, TGTableScreenTextAccepts(0, @"abc", NSMakeRange(3, 0), @"defgh"), "a row with no limit accepts any text");
	TGTestExpectTrue(&outcome, TGTableScreenTextAccepts(5, @"abc", NSMakeRange(3, 0), @"de"), "text up to the limit is accepted");
	TGTestExpectTrue(&outcome, !TGTableScreenTextAccepts(5, @"abc", NSMakeRange(3, 0), @"def"), "text past the limit is refused");
	TGTestExpectTrue(&outcome, !TGTableScreenTextAccepts(5, @"abc", NSMakeRange(4, 0), @"x"), "a range past the end is refused");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestLoadMoreStatusAndReuse(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTableScreenShouldRequestMore(YES, YES, NO, 7, 10, 3), "a row within the threshold of the end asks for more");
	TGTestExpectTrue(&outcome, !TGTableScreenShouldRequestMore(YES, YES, NO, 6, 10, 3), "a row outside the threshold does not ask");
	TGTestExpectTrue(&outcome, !TGTableScreenShouldRequestMore(YES, YES, YES, 9, 10, 3), "a request already in flight is not repeated");
	TGTestExpectTrue(&outcome, !TGTableScreenShouldRequestMore(NO, YES, NO, 9, 10, 3), "a section with no more rows does not ask");
	TGTestExpectTrue(&outcome, !TGTableScreenShouldRequestMore(YES, NO, NO, 9, 10, 3), "a section with no load action does not ask");
	TGTestExpectTrue(&outcome, [TGTableSectionStatusText(YES, @"Loading", YES, @"Failed", YES, @"Empty") isEqualToString:@"Loading"], "loading wins over failure and empty");
	TGTestExpectTrue(&outcome, [TGTableSectionStatusText(NO, nil, YES, @"Failed", YES, @"Empty") isEqualToString:@"Failed"], "a failed load without a loading footer shows the failure");
	TGTestExpectTrue(&outcome, [TGTableSectionStatusText(NO, nil, NO, nil, YES, @"Empty") isEqualToString:@"Empty"], "an empty section shows its empty footer");
	TGTestExpectTrue(&outcome, TGTableSectionStatusText(YES, nil, NO, nil, NO, @"Empty") == nil, "a footer that is not set gives no status");
	TGTestExpectTrue(&outcome, !TGTableScreenIsSubtitled(TGTableRowKindValue, NO), "a plain value row is not subtitled");
	TGTestExpectTrue(&outcome, TGTableScreenIsSubtitled(TGTableRowKindValue, YES), "an avatared row is subtitled");
	TGTestExpectTrue(&outcome, [TGTableScreenReuseIdentifier(NO, NO, 1, 2) isEqualToString:@"row"], "a plain row reuses the plain identifier");
	TGTestExpectTrue(&outcome, [TGTableScreenReuseIdentifier(YES, YES, 1, 2) isEqualToString:@"source.1.2"], "an avatared row reuses the source identifier");
	TGTestExpectTrue(&outcome, [TGTableScreenReuseIdentifier(YES, NO, 1, 2) isEqualToString:@"subtitle.1.2"], "a subtitled row reuses the subtitle identifier");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestFooterReturnChoiceAndEdit(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGTableScreenFooterAction(0, YES, 40) == TGTableFooterActionRemove, "a zero footer height removes an existing footer");
	TGTestExpectTrue(&outcome, TGTableScreenFooterAction(0, NO, 0) == TGTableFooterActionKeep, "a zero footer height with no footer keeps nothing");
	TGTestExpectTrue(&outcome, TGTableScreenFooterAction(40, YES, 40) == TGTableFooterActionKeep, "a footer of the same height is kept");
	TGTestExpectTrue(&outcome, TGTableScreenFooterAction(40, YES, 20) == TGTableFooterActionReplace, "a footer of another height is replaced");
	TGTestExpectTrue(&outcome, TGTableScreenFooterAction(40, NO, 0) == TGTableFooterActionReplace, "a new footer is added");
	TGTestExpectTrue(&outcome, TGTableScreenReturnAction(YES, NO, NO) == TGTableReturnActionSubmit, "a submit action wins over moving on");
	TGTestExpectTrue(&outcome, TGTableScreenReturnAction(NO, YES, YES) == TGTableReturnActionFocusNext, "return moves to the next text row when asked");
	TGTestExpectTrue(&outcome, TGTableScreenReturnAction(NO, YES, NO) == TGTableReturnActionResign, "return with no next text row resigns");
	TGTestExpectTrue(&outcome, TGTableScreenReturnAction(NO, NO, YES) == TGTableReturnActionResign, "return that does not move on resigns");
	NSArray *options = @[[TGTableOption optionWithTitle:@"A" value:1], [TGTableOption optionWithTitle:@"B" value:2]];
	NSArray *titles = TGTableScreenChoiceTitles(options, 2);
	TGTestExpectTrue(&outcome, [titles[0] isEqualToString:@"A"] && [titles[1] isEqualToString:@"B ✓"], "the current choice carries a check mark");
	TGTestExpectTrue(&outcome, [TGTableScreenDetailText(YES, @"x", @"x", @"Copied", @"Detail") isEqualToString:@"Copied"], "a copied row shows the copied text");
	TGTestExpectTrue(&outcome, [TGTableScreenDetailText(YES, @"y", @"x", @"Copied", @"Detail") isEqualToString:@"Detail"], "another row shows its detail");
	TGTestExpectTrue(&outcome, [TGTableScreenDetailText(NO, @"x", @"x", @"Copied", @"Detail") isEqualToString:@"Detail"], "a row that is not copyable shows its detail");
	TGTestExpectTrue(&outcome, !TGTableScreenCanEditRow(YES, YES, NO), "a row that cannot be removed is not editable");
	TGTestExpectTrue(&outcome, TGTableScreenCanEditRow(NO, NO, YES), "a section remove makes the row editable");
	TGTestExpectTrue(&outcome, !TGTableScreenCanEditRow(NO, NO, NO), "a row with no remove action is not editable");
	return outcome;
}
