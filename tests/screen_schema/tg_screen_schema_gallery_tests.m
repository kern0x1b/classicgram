#import "tg_screen_schema_gallery_tests.h"
#import <Foundation/Foundation.h>
#import "TGGalleryScreen.h"
#import "TGGalleryScreenStub.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"

static TGGalleryScreenStub *TGScreenSchemaGallerySource(void) {
	return [[TGGalleryScreenStub alloc] init];
}

@interface TGScreenSchemaListedGallerySource : TGGalleryScreenStub
@end

@implementation TGScreenSchemaListedGallerySource

- (NSArray *)gallerySections {
	return @[ [TGTableSection sectionWithIdentifier:@"listed_a" header:@"A" footer:nil],
		[TGTableSection sectionWithIdentifier:@"listed_b" header:@"B" footer:nil] ];
}

- (NSArray *)galleryIndexTitles {
	return @[ @"A", @"B" ];
}

@end

TGTestOutcome TGScreenSchemaGalleryTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGGalleryScreenBuild(TGScreenSchemaGallerySource());
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Done"], "the gallery screen is titled Done");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 14, "the gallery lists every component state in twelve sections, the formats in one more and the editable list in the last");

	return outcome;
}

TGTestOutcome TGScreenSchemaGalleryTestRowKinds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGGalleryScreenBuild(TGScreenSchemaGallerySource());
	NSMutableSet *kinds = [NSMutableSet set];
	for (TGTableSection *section in screen.sections) {
		for (TGTableRow *row in section.rows) {
			[kinds addObject:@(row.kind)];
		}
	}
	TGTestExpectTrue(&outcome, [kinds containsObject:@(TGTableRowKindValue)], "the gallery shows a value row");
	TGTestExpectTrue(&outcome, [kinds containsObject:@(TGTableRowKindSwitch)], "the gallery shows a switch row");
	TGTestExpectTrue(&outcome, [kinds containsObject:@(TGTableRowKindDisclosure)], "the gallery shows a disclosure row");
	TGTestExpectTrue(&outcome, [kinds containsObject:@(TGTableRowKindLink)], "the gallery shows a link row");
	TGTestExpectTrue(&outcome, [kinds containsObject:@(TGTableRowKindAction)], "the gallery shows an action row");
	TGTestExpectTrue(&outcome, [kinds containsObject:@(TGTableRowKindDestructiveAction)], "the gallery shows a destructive row");
	TGTestExpectTrue(&outcome, [kinds containsObject:@(TGTableRowKindSubtitle)], "the gallery shows a subtitle row");
	TGTestExpectTrue(&outcome, [kinds containsObject:@(TGTableRowKindAvatar)], "the gallery shows an avatar row");
	TGTestExpectTrue(&outcome, [kinds containsObject:@(TGTableRowKindImage)], "the gallery shows an image row");
	TGTestExpectTrue(&outcome, [kinds containsObject:@(TGTableRowKindText)], "the gallery shows a text row");

	return outcome;
}

TGTestOutcome TGScreenSchemaGalleryTestUniqueRows(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGGalleryScreenBuild(TGScreenSchemaGallerySource());
	NSMutableSet *identifiers = [NSMutableSet set];
	NSUInteger rows = 0;
	for (TGTableSection *section in screen.sections) {
		for (TGTableRow *row in section.rows) {
			[identifiers addObject:row.identifier];
			rows++;
		}
	}
	TGTestExpectTrue(&outcome, rows > 0, "the gallery has rows to identify");
	TGTestExpectEqualInteger(&outcome, identifiers.count, rows, "every gallery row has its own identifier");

	return outcome;
}

TGTestOutcome TGScreenSchemaGalleryTestSectionList(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGGalleryScreenBuild([[TGScreenSchemaListedGallerySource alloc] init]);
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 16, "the gallery appends the two listed sections to its fourteen");
	TGTableSection *last = screen.sections.lastObject;
	TGTestExpectTrue(&outcome, [last.header isEqualToString:@"B"], "the listed sections keep the order the source gives them");
	NSArray *titles = @[ @"A", @"B" ];
	TGTestExpectTrue(&outcome, [screen.sectionIndexTitles isEqualToArray:titles], "the gallery takes its section index titles from the source");

	return outcome;
}

@interface TGScreenSchemaSegmentedGallerySource : TGGalleryScreenStub

@property (nonatomic, assign) NSInteger chosen;

@end

@implementation TGScreenSchemaSegmentedGallerySource

- (NSArray *)gallerySegments {
	return @[ @"One", @"Two" ];
}

- (NSInteger)gallerySegment {
	return 1;
}

- (void)gallerySelectSegment:(NSInteger)value {
	self.chosen = value;
}

@end

TGTestOutcome TGScreenSchemaGalleryTestSegmentedBar(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaSegmentedGallerySource *source = [[TGScreenSchemaSegmentedGallerySource alloc] init];
	TGTableScreen *screen = TGGalleryScreenBuild(source);
	NSArray *titles = @[ @"One", @"Two" ];
	TGTestExpectTrue(&outcome, [screen.segmentedTitles isEqualToArray:titles], "the gallery takes the segment titles from the source");
	TGTestExpectEqualInteger(&outcome, screen.segmentedSelected, 1, "the gallery selects the segment the source names");
	TGTestExpectTrue(&outcome, !screen.segmentedInTop, "the gallery keeps its segmented bar in the header");
	screen.segmentedAction(0);
	TGTestExpectEqualInteger(&outcome, source.chosen, 0, "a tapped segment reaches the select setter with its index");

	return outcome;
}

@interface TGScreenSchemaBottomGallerySource : TGGalleryScreenStub

@property (nonatomic, assign) NSInteger pressed;

@end

@implementation TGScreenSchemaBottomGallerySource

- (NSString *)galleryBottomTitle {
	return @"Join";
}

- (BOOL)galleryFlag {
	return NO;
}

- (void)galleryBottomPressed {
	self.pressed++;
}

@end

@interface TGScreenSchemaSearchGallerySource : TGGalleryScreenStub

@property (nonatomic, assign) NSInteger submitted;

@end

@implementation TGScreenSchemaSearchGallerySource

- (NSString *)galleryValue {
	return @"No results";
}

- (void)galleryRefresh {
	self.submitted++;
}

@end

TGTestOutcome TGScreenSchemaGalleryTestSearchStatus(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaSearchGallerySource *source = [[TGScreenSchemaSearchGallerySource alloc] init];
	TGTableScreen *screen = TGGalleryScreenBuild(source);
	TGTestExpectTrue(&outcome, [screen.searchStatus isEqualToString:@"No results"], "the gallery takes the search status from the source");
	screen.searchSubmitted();
	TGTestExpectEqualInteger(&outcome, source.submitted, 1, "the search key runs the submitted action of the source");

	return outcome;
}

TGTestOutcome TGScreenSchemaGalleryTestBottomButton(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaBottomGallerySource *source = [[TGScreenSchemaBottomGallerySource alloc] init];
	TGTableScreen *screen = TGGalleryScreenBuild(source);
	TGTestExpectTrue(&outcome, [screen.bottomButtonTitle isEqualToString:@"Join"], "the gallery takes the bottom button title from the source");
	TGTestExpectTrue(&outcome, !screen.bottomButtonEnabled, "the gallery takes the bottom button enabled state from the source");
	TGTestExpectTrue(&outcome, screen.bottomButtonHidden, "the gallery hides the bottom button while its visible getter is false");
	screen.bottomButtonAction();
	TGTestExpectEqualInteger(&outcome, source.pressed, 1, "a tapped bottom button runs the action of the source");

	return outcome;
}
