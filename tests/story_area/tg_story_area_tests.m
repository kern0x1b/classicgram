#import "tg_story_area_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "../../src/Model/TGStoryArea.h"

TGTestOutcome TGStoryAreaTestKeepsTypeAndPosition(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStoryArea *area = [TDStoryArea objectWithJSON:TDFixtureJSON(@"storyArea", @{
		@"position" : TDFixtureJSON(@"areaPosition", @{
			@"x_percentage" : @10.0,
			@"width_percentage" : @30.0,
		}),
		@"type" : TDFixtureJSON(@"storyAreaTypeLink", @{ @"url" : @"https://a.example"}),
	})];
	NSArray<TGStoryArea *> *models = [TGStoryArea areasOfStoryAreas:@[ area ]];

	TGTestExpectEqualInteger(&outcome, models.count, 1,
			"each story area becomes one model");
	TGTestExpectTrue(&outcome, models.firstObject.type.kind == TDStoryAreaTypeKindStoryAreaTypeLink,
			"the model keeps the area's type, so its kind is read from the TD object");
	TGTestExpectTrue(&outcome,
			[((TDStoryAreaTypeLink *)models.firstObject.type).url isEqualToString:@"https://a.example"],
			"the link's url is read through the kept type");
	TGTestExpectEqualDouble(&outcome, models.firstObject.position.xPercentage, 10.0, 0.0001,
			"the model keeps the area's x position");
	TGTestExpectEqualDouble(&outcome, models.firstObject.position.widthPercentage, 30.0, 0.0001,
			"the model keeps the area's width");

	return outcome;
}

TGTestOutcome TGStoryAreaTestNoAreasMakeNoModels(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, [TGStoryArea areasOfStoryAreas:@[]].count, 0,
			"a story without areas yields no models");
	TGTestExpectEqualInteger(&outcome, [TGStoryArea areasOfStoryAreas:nil].count, 0,
			"a missing area list yields no models");

	return outcome;
}
