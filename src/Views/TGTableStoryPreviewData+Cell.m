#import "TGTableStoryPreviewData.h"
#import "TGTableStoryPreviewCell.h"

@implementation TGTableStoryPreviewData (Cell)

- (Class)slotCellClass {
	return [TGTableStoryPreviewCell class];
}

@end
