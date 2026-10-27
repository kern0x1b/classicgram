#import <Foundation/Foundation.h>

@protocol TGTableSlotData <NSObject>

- (Class)slotCellClass;
- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data;

@end

@protocol TGTableSlotCell <NSObject>

- (void)configureWithSlotData:(id<TGTableSlotData>)data;

@end
