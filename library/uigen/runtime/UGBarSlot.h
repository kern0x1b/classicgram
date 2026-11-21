#import <UIKit/UIKit.h>
#import "UGTableSlot.h"

@class UGChip;

@interface UGChipBarItem : NSObject

@property (nonatomic, assign) BOOL hidden;
@property (nonatomic, copy) NSArray *chips;
@property (nonatomic, copy) void (^action)(NSInteger index);

@end

@interface UGButtonBarItem : NSObject

@property (nonatomic, assign) BOOL hidden;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL selected;
@property (nonatomic, copy) dispatch_block_t action;
@property (nonatomic, copy) void (^sheetAction)(UIView *fromView);

@end

@interface UGBarSlotData : NSObject <UGTableSlotData>

+ (instancetype)barWithHeight:(CGFloat)height;

@property (nonatomic, assign, readonly) CGFloat height;
@property (nonatomic, copy, readonly) NSArray *items;

- (UGChipBarItem *)addChips;
- (UGButtonBarItem *)addButton;

@end

@interface UGBarSlotCell : UITableViewCell <UGTableSlotCell>

@end
