#import "TGTableLocationMapData.h"
#import "TGTableLocationMapCell.h"

@implementation TGTableLocationMapData (Cell)

- (Class)slotCellClass {
	return [TGTableLocationMapCell class];
}

@end
