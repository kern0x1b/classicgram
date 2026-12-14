#import "tg_grouped_list_background_tests.h"

#import "../../src/Theme/TGListBackground.h"

#import <Foundation/Foundation.h>

TGTestOutcome TGGroupedListBackgroundTestWithoutTheTile(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	UIColor *fallback = [UIColor greenColor];
	UIColor *background = TGGroupedListBackgroundWith(nil, fallback);

	TGTestExpectTrue(&outcome, background == fallback,
			"without the tile a grouped list takes the colour the screen supplies");
	TGTestExpectTrue(&outcome, background.patternImage == nil,
			"and it is not a tile that is not there");

	return outcome;
}

TGTestOutcome TGGroupedListBackgroundTestTheTileIsTheBackground(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGHostSetNamedImageSize(@"SettingsBackground.png", CGSizeMake(320, 35));
	UIImage *pattern = [UIImage imageNamed:@"SettingsBackground.png"];
	UIColor *background = TGGroupedListBackgroundWith(pattern, [UIColor greenColor]);

	TGTestExpectTrue(&outcome, background.patternImage != nil,
			"every grouped list stands on the settings tile, where all but the settings "
			"root and the profile screens used to be plain white");

	return outcome;
}

TGTestOutcome TGGroupedListBackgroundTestTheTileIsBuiltOnce(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGHostSetNamedImageSize(@"SettingsBackground.png", CGSizeMake(320, 35));
	UIImage *pattern = [UIImage imageNamed:@"SettingsBackground.png"];
	UIColor *first = TGGroupedListBackgroundWith(pattern, [UIColor greenColor]);
	UIColor *second = TGGroupedListBackgroundWith(pattern, [UIColor greenColor]);

	TGTestExpectTrue(&outcome, first == second,
			"the tiled colour is built once and handed to every screen that asks");

	return outcome;
}
