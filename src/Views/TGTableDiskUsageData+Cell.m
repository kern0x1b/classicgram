#import "TGTableDiskUsageData.h"
#import "TGTableDiskUsageCell.h"

@implementation TGTableDiskUsageData (Cell)

- (Class)slotCellClass {
	return [TGTableDiskUsageCell class];
}

@end
