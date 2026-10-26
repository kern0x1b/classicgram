#import "tg_screen_schema_styled_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"

TGTestOutcome TGScreenSchemaStyledTestRow(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:@"logo" title:@"Name" subtitle:@"Detail" action:nil];
	TGTestExpectTrue(&outcome, row.titleStyle == TGTableTextStyleDefault && row.detailStyle == TGTableTextStyleDefault
		&& row.detailLines == 1 && !row.disclosed,
		"a subtitle row keeps the default styles, one detail line and no disclosure");

	TGTableRow *styled = [row styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem
									   detailLines:2 disclosed:YES];
	TGTestExpectTrue(&outcome, styled == row, "styling a row returns the same row");
	TGTestExpectTrue(&outcome, row.titleStyle == TGTableTextStyleBold17 && row.detailStyle == TGTableTextStyleSystem
		&& row.detailLines == 2 && row.disclosed,
		"styling sets the title style, the detail style, the detail lines and the disclosure");

	return outcome;
}
