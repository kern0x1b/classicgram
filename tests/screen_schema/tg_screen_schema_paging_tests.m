#import "tg_screen_schema_paging_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableSection.h"

TGTestOutcome TGScreenSchemaPagingTestLoadMore(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"messages" header:nil footer:nil];
	TGTestExpectTrue(&outcome, !section.hasMore && section.loadMoreAction == nil,
		"a section has no more pages and no load action unless it pages");

	__block NSUInteger loads = 0;
	section.hasMore = YES;
	section.loadMoreAction = ^{ loads++; };
	section.loadMoreAction();
	TGTestExpectTrue(&outcome, section.hasMore && loads == 1, "a paged section keeps its more flag and loads the next page");

	return outcome;
}
