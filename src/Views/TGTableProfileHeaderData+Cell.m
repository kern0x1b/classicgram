#import "TGTableProfileHeaderData.h"
#import "TGTableProfileHeaderCell.h"

@implementation TGTableProfileHeaderData (Cell)

- (Class)slotCellClass {
	return [TGTableProfileHeaderCell class];
}

@end
