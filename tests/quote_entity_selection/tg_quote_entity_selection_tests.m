#import "tg_quote_entity_selection_tests.h"
#import "TDFixtures.h"
#import "../../src/Screens/Chat/TGQuoteEntitySelection.h"
#import "../../src/Wire/Message/TGMessageModel.h"

static TDTextEntity *TGQuoteEntityTestEntity(NSString *typeName, NSInteger offset, NSInteger length) {
	return TGTypedEntityMake(offset, length, [TDTextEntityType objectWithJSON:@{@"@type" : typeName}]);
}

TGTestOutcome TGQuoteEntitySelectionTestEmptySelectionReturnsNoEntities(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *entities = @[TGQuoteEntityTestEntity(@"textEntityTypeBold", 0, 5)];
	NSArray *result = TGQuoteEntitiesForSelectedRange(entities, NSMakeRange(3, 0));

	TGTestExpectEqualInteger(&outcome, result.count, 0,
			"a zero-length selection must never carry any entity into the quote");

	return outcome;
}

TGTestOutcome TGQuoteEntitySelectionTestEntityFullyInsideSelectionKeepsLengthAndShiftsOffset(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *entities = @[TGQuoteEntityTestEntity(@"textEntityTypeBold", 5, 3)];
	NSArray *result = TGQuoteEntitiesForSelectedRange(entities, NSMakeRange(2, 20));

	TGTestExpectEqualInteger(&outcome, result.count, 1,
			"an entity fully inside the selection must be kept");
	TDTextEntity *shifted = result.firstObject;
	TGTestExpectEqualInteger(&outcome, shifted.offset, 3,
			"offset must be relative to the start of the selection");
	TGTestExpectEqualInteger(&outcome, shifted.length, 3,
			"length must be unchanged when the entity is not clipped");

	return outcome;
}

TGTestOutcome TGQuoteEntitySelectionTestEntityFullyOutsideSelectionIsDropped(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *entities = @[TGQuoteEntityTestEntity(@"textEntityTypeItalic", 0, 2)];
	NSArray *result = TGQuoteEntitiesForSelectedRange(entities, NSMakeRange(10, 5));

	TGTestExpectEqualInteger(&outcome, result.count, 0,
			"an entity that ends before the selection starts must not appear in the quote");

	return outcome;
}

TGTestOutcome TGQuoteEntitySelectionTestEntityClippedAtSelectionStart(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *entities = @[TGQuoteEntityTestEntity(@"textEntityTypeBold", 0, 10)];
	NSArray *result = TGQuoteEntitiesForSelectedRange(entities, NSMakeRange(5, 10));

	TGTestExpectEqualInteger(&outcome, result.count, 1,
			"an entity that starts before the selection must be clipped, not dropped");
	TDTextEntity *shifted = result.firstObject;
	TGTestExpectEqualInteger(&outcome, shifted.offset, 0,
			"the clipped entity must start at the beginning of the quote");
	TGTestExpectEqualInteger(&outcome, shifted.length, 5,
			"only the part of the entity inside the selection must be kept");

	return outcome;
}

TGTestOutcome TGQuoteEntitySelectionTestEntityClippedAtSelectionEnd(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *entities = @[TGQuoteEntityTestEntity(@"textEntityTypeUnderline", 8, 10)];
	NSArray *result = TGQuoteEntitiesForSelectedRange(entities, NSMakeRange(0, 10));

	TGTestExpectEqualInteger(&outcome, result.count, 1,
			"an entity that extends past the selection end must be clipped, not dropped");
	TDTextEntity *shifted = result.firstObject;
	TGTestExpectEqualInteger(&outcome, shifted.offset, 8,
			"the clipped entity keeps its position relative to the selection start");
	TGTestExpectEqualInteger(&outcome, shifted.length, 2,
			"only the part of the entity inside the selection must be kept");

	return outcome;
}

TGTestOutcome TGQuoteEntitySelectionTestEntitySpanningWholeSelectionIsClippedBothSides(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *entities = @[TGQuoteEntityTestEntity(@"textEntityTypeSpoiler", 0, 100)];
	NSArray *result = TGQuoteEntitiesForSelectedRange(entities, NSMakeRange(5, 10));

	TGTestExpectEqualInteger(&outcome, result.count, 1,
			"an entity that spans the entire selection must still be represented once");
	TDTextEntity *shifted = result.firstObject;
	TGTestExpectEqualInteger(&outcome, shifted.offset, 0,
			"an entity that starts before the selection must be re-based to offset zero");
	TGTestExpectEqualInteger(&outcome, shifted.length, 10,
			"the kept length must equal the selection length when the entity covers it entirely");

	return outcome;
}

TGTestOutcome TGQuoteEntitySelectionTestOtherFieldsArePreservedAfterAdjustment(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDTextEntity *entity = TGTypedEntityMake(2, 3,
			[TDTextEntityType objectWithJSON:TDFixtureJSON(@"textEntityTypeCustomEmoji", @{ @"custom_emoji_id" : @"998877"})]);
	NSArray *result = TGQuoteEntitiesForSelectedRange(@[entity], NSMakeRange(0, 10));

	TGTestExpectEqualInteger(&outcome, result.count, 1,
			"the entity must still be included when it fits inside the selection");
	TDTextEntity *shifted = result.firstObject;
	TGTestExpectTrue(&outcome, shifted.type.kind == TDTextEntityTypeKindTextEntityTypeCustomEmoji,
			"the entity kind must survive the range adjustment untouched");
	TGTestExpectEqualLongLong(&outcome, ((TDTextEntityTypeCustomEmoji *)shifted.type).customEmojiId, 998877,
			"fields other than offset and length must be carried over unchanged");

	return outcome;
}
