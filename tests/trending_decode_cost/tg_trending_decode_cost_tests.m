#import "tg_trending_decode_cost_tests.h"
#import "TDFixtures.h"
#import "TDPoint.h"
#import "TDUpdate.h"
#import "TDUpdateTrendingStickerSets.h"
#import "TDTrendingStickerSets.h"
#import "TDObject+Decode.h"
#import <objc/runtime.h>

static const NSInteger TGTrendingDecodeSets = 150;
static const NSInteger TGTrendingDecodeCovers = 5;
static const NSInteger TGTrendingDecodeCommands = 30;

static NSUInteger gTGTrendingPointInitCount = 0;
static IMP gTGTrendingPointOriginalInit = NULL;

static id TGTrendingCountedPointInit(id self, SEL command, NSDictionary *json) {
	gTGTrendingPointInitCount++;
	return ((id (*)(id, SEL, NSDictionary *))gTGTrendingPointOriginalInit)(self, command, json);
}

static NSDictionary *TGTrendingDecodeLargeUpdate(void) {
	NSMutableArray *commands = [NSMutableArray arrayWithCapacity:TGTrendingDecodeCommands];
	for (NSInteger command = 0; command < TGTrendingDecodeCommands; command++)
		[commands addObject:TDFixtureJSON(@"vectorPathCommandLine", @{
			@"end_point" : TDFixtureJSON(@"point", @{ @"x" : @(command * 0.5), @"y" : @(command * 0.25) }),
		})];
	NSDictionary *outline = TDFixtureJSON(@"outline", @{
		@"paths" : @[TDFixtureJSON(@"closedVectorPath", @{ @"commands" : commands })],
	});

	NSMutableArray *sets = [NSMutableArray arrayWithCapacity:TGTrendingDecodeSets];
	for (NSInteger set = 0; set < TGTrendingDecodeSets; set++) {
		NSMutableArray *covers = [NSMutableArray arrayWithCapacity:TGTrendingDecodeCovers];
		for (NSInteger cover = 0; cover < TGTrendingDecodeCovers; cover++)
			[covers addObject:TDFixtureJSON(@"sticker", @{
				@"id" : [@(1000 + set * TGTrendingDecodeCovers + cover) stringValue],
				@"set_id" : [@(7000 + set) stringValue],
			})];
		[sets addObject:TDFixtureJSON(@"stickerSetInfo", @{
			@"id" : [@(7000 + set) stringValue],
			@"title" : [NSString stringWithFormat:@"Set %ld", (long)set],
			@"name" : [NSString stringWithFormat:@"set_%ld", (long)set],
			@"size" : @(TGTrendingDecodeCovers),
			@"covers" : covers,
			@"thumbnail_outline" : outline,
		})];
	}

	return TDFixtureJSON(@"updateTrendingStickerSets", @{
		@"sticker_sets" : TDFixtureJSON(@"trendingStickerSets", @{
			@"total_count" : @(TGTrendingDecodeSets),
			@"sets" : sets,
		}),
	});
}

TGTestOutcome TGTrendingDecodeCostTestBuildsEachPointOnce(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *json = TGTrendingDecodeLargeUpdate();
	NSUInteger expected = (NSUInteger)(TGTrendingDecodeSets * TGTrendingDecodeCommands);

	Method method = class_getInstanceMethod([TDPoint class], @selector(initWithJSON:));
	gTGTrendingPointOriginalInit = method_setImplementation(method, (IMP)TGTrendingCountedPointInit);
	gTGTrendingPointInitCount = 0;

	CFAbsoluteTime started = CFAbsoluteTimeGetCurrent();
	TDUpdate *update = [TDUpdate decodeJSON:json source:TGDecodeSourceUpdate];
	double cost = (CFAbsoluteTimeGetCurrent() - started) * 1000.0;

	method_setImplementation(method, gTGTrendingPointOriginalInit);
	NSUInteger created = gTGTrendingPointInitCount;

	fprintf(stdout, "       TRENDING_UPDATE_DECODE_MS %.2f\n", cost);
	fprintf(stdout, "       TRENDING_UPDATE_POINT_INITS %lu\n", (unsigned long)created);

	TGTestExpectTrue(&outcome, [update isKindOfClass:TDUpdateTrendingStickerSets.class],
		"a large updateTrendingStickerSets decodes into a typed update");
	TGTestExpectEqualInteger(&outcome, [(TDUpdateTrendingStickerSets *)update stickerSets].sets.count, TGTrendingDecodeSets,
		"the large update carries every sticker set");
	TGTestExpectEqualInteger(&outcome, created, expected,
		"every point in the outline is built once, not once per validation level");

	return outcome;
}
