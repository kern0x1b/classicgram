#import "tg_screen_schema_country_picker_tests.h"
#import <Foundation/Foundation.h>
#import "TGCountryRowModel.h"

static NSArray *TGScreenSchemaCountry(void) {
	return @[ @"Austria", @"A", @"+43", @"AT", @"Austria" ];
}

TGTestOutcome TGScreenSchemaCountryPickerTestSectioned(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGCountryRowModel *model = [TGCountryRowModel modelWithCountry:TGScreenSchemaCountry() sectionTitle:@"A"];
	TGTestExpectTrue(&outcome, [model.identifier isEqualToString:@"AT_+43"], "a row is identified by its country and dial code");
	TGTestExpectTrue(&outcome, [model.title isEqualToString:@"Austria"], "the title is the country name");
	TGTestExpectTrue(&outcome, [model.code isEqualToString:@"+43"], "the code is the dial code");
	TGTestExpectTrue(&outcome, [model.sectionTitle isEqualToString:@"A"], "a sectioned row carries its section title");
	TGTestExpectTrue(&outcome, model.reservesIndex, "a sectioned row leaves room for the index");

	return outcome;
}

TGTestOutcome TGScreenSchemaCountryPickerTestFiltered(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGCountryRowModel *model = [TGCountryRowModel modelWithCountry:TGScreenSchemaCountry() sectionTitle:nil];
	TGTestExpectTrue(&outcome, model.sectionTitle != nil && model.sectionTitle.length == 0, "a filtered row has an empty, never nil, section title");
	TGTestExpectTrue(&outcome, !model.reservesIndex, "a filtered row takes the whole width");
	TGTestExpectTrue(&outcome, [model.country isEqualToArray:TGScreenSchemaCountry()], "the row keeps its country for the pick");

	return outcome;
}
