#import "TGTableChartData.h"
#import "TGTableChartCell.h"

@implementation TGTableChartData (Cell)

- (Class)slotCellClass {
	return [TGTableChartCell class];
}

@end
