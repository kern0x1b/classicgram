#import "tg_story_album_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "../../src/Model/TGStoryAlbum.h"

TGTestOutcome TGStoryAlbumTestKeepsIdAndName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStoryAlbum *album = [TDStoryAlbum objectWithJSON:TDFixtureJSON(@"storyAlbum", @{ @"id" : @55, @"name" : @"Trips"})];
	NSArray<TGStoryAlbum *> *models = [TGStoryAlbum albumsOfStoryAlbums:@[ album ]];

	TGTestExpectEqualInteger(&outcome, models.count, 1,
			"each story album becomes one model");
	TGTestExpectEqualLongLong(&outcome, models.firstObject.albumId, 55,
			"a story album's id must be kept");
	TGTestExpectTrue(&outcome, [models.firstObject.name isEqualToString:@"Trips"],
			"a story album's name must be kept");

	return outcome;
}

TGTestOutcome TGStoryAlbumTestDropsAlbumsWithoutId(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStoryAlbum *untitled = [TDStoryAlbum objectWithJSON:TDFixtureJSON(@"storyAlbum", @{ @"name" : @"Untitled"})];
	TGTestExpectEqualInteger(&outcome, [TGStoryAlbum albumsOfStoryAlbums:@[ untitled ]].count, 0,
			"a story album with no id must not be fabricated into a model");
	TGTestExpectEqualInteger(&outcome, [TGStoryAlbum albumsOfStoryAlbums:nil].count, 0,
			"a missing album list must yield no models");

	return outcome;
}
