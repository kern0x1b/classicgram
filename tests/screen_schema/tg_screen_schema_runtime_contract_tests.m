#import "tg_screen_schema_runtime_contract_tests.h"
#import <UIKit/UIKit.h>
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"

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
