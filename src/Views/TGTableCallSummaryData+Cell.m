#import "TGTableCallSummaryData.h"
#import "TGTableCallSummaryCell.h"

@implementation TGTableCallSummaryData (Cell)

- (Class)slotCellClass {
	return [TGTableCallSummaryCell class];
}

@end
