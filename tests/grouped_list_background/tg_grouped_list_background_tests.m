#import "tg_grouped_list_background_tests.h"

#import "../../src/Theme/TGListBackground.h"

#import <Foundation/Foundation.h>

TGTestOutcome TGGroupedListBackgroundTestTheTileIsTheBackground(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGHostSetNamedImageSize(@"SettingsBackground.png", CGSizeMake(320, 35));
	UIImage *pattern = [UIImage imageNamed:@"SettingsBackground.png"];
	UIColor *background = TGGroupedListBackgroundWith(pattern);

	TGTestExpectTrue(&outcome, background.patternImage == pattern,
			"every grouped list stands on the settings tile, where all but the settings "
			"root and the profile screens used to be plain white");

	return outcome;
}

TGTestOutcome TGGroupedListBackgroundTestTheTileIsBuiltOnce(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGHostSetNamedImageSize(@"SettingsBackground.png", CGSizeMake(320, 35));
	UIImage *pattern = [UIImage imageNamed:@"SettingsBackground.png"];
	UIColor *first = TGGroupedListBackgroundWith(pattern);
	UIColor *second = TGGroupedListBackgroundWith(pattern);

	TGTestExpectTrue(&outcome, first == second,
			"the tiled colour is built once and handed to every screen that asks");

	return outcome;
}
