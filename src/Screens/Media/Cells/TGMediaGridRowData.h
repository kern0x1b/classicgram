#import <UIKit/UIKit.h>
#import "TGTableSlot.h"
#import "TGMediaGridCell.h"

@class TGViewRecycler;
@class TGMediaViewItem;

@interface TGMediaGridRowData : NSObject <TGTableSlotData>

@property (nonatomic, strong) NSArray *items;
@property (nonatomic, assign) NSInteger baseIndex;
@property (nonatomic, strong) TGViewRecycler *recycler;
@property (nonatomic, weak) id<TGMediaGridCellDelegate> gridDelegate;
@property (nonatomic, copy) UIImage * (^instantThumbnailProvider)(TGMediaViewItem *item);

+ (instancetype)dataWithRow:(TGMediaGridRowData *)row;

@end
