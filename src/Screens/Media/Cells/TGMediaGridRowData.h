#import <UIKit/UIKit.h>
#import "TGTableSlot.h"
#import "TGMediaGridCell.h"

@class TGViewRecycler;

@interface TGMediaGridRowData : NSObject <TGTableSlotData>

@property (nonatomic, strong) NSArray *items;
@property (nonatomic, assign) NSInteger baseIndex;
@property (nonatomic, strong) TGViewRecycler *recycler;
@property (nonatomic, weak) id<TGMediaGridCellDelegate> gridDelegate;
@property (nonatomic, copy) UIImage * (^instantThumbnailProvider)(NSDictionary *item);

+ (instancetype)dataWithRow:(TGMediaGridRowData *)row;

@end
