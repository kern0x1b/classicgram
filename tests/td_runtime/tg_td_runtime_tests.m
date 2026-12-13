#import "tg_td_runtime_tests.h"
#import "TDLib.h"
#import <Foundation/Foundation.h>

// A typed object built with plain -init, as the entity and type helpers in src/ do, must name its TDLib
// type. Without that, its typeName and jsonRepresentation have no @type and TDLib rejects the request.

TGTestOutcome TGTDRuntimeTestConcreteInitNamesItsType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDTextEntityTypeBold *bold = [[TDTextEntityTypeBold alloc] init];
	TGTestExpectTrue(&outcome, [bold.typeName isEqualToString:@"textEntityTypeBold"],
			"a concrete class built with plain init must name its TDLib type");
	TGTestExpectTrue(&outcome, [[TDTextEntityTypeBold tdTypeName] isEqualToString:bold.typeName],
			"the typeName of a plain-init object must equal the class's tdTypeName");

	return outcome;
}

TGTestOutcome TGTDRuntimeTestConcreteInitEncodesTypeInJSON(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDTextEntityTypeBold *bold = [[TDTextEntityTypeBold alloc] init];
	NSDictionary *json = bold.jsonRepresentation;
	TGTestExpectTrue(&outcome, [json[@"@type"] isEqualToString:@"textEntityTypeBold"],
			"the JSON of a plain-init object must carry the @type that TDLib requires");

	TDTextEntityType *decoded = [TDTextEntityType objectWithJSON:json];
	TGTestExpectTrue(&outcome, [decoded isKindOfClass:TDTextEntityTypeBold.class],
			"the encoded JSON must decode back to the same concrete class");

	return outcome;
}

TGTestOutcome TGTDRuntimeTestAbstractInitHasNoType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDTextEntityType *abstract = [[TDTextEntityType alloc] init];
	TGTestExpectTrue(&outcome, abstract.typeName == nil,
			"an abstract class has no tdTypeName, so plain init leaves the type name empty");

	return outcome;
}
