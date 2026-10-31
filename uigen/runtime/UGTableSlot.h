#import <Foundation/Foundation.h>

@protocol UGTableSlotData <NSObject>

- (Class)slotCellClass;
- (BOOL)isEqualToSlotData:(id<UGTableSlotData>)data;

@end

@protocol UGTableSlotCell <NSObject>

- (void)configureWithSlotData:(id<UGTableSlotData>)data;
@optional
- (void)endDisplayingSlot;

@end
