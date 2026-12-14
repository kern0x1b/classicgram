#import "TGCallsItem.h"
#import "TGCallListCell.h"

@implementation TGCallsItem (Cell)

- (Class)slotCellClass {
	return [TGCallListCell class];
}

@end
