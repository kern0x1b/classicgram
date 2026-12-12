#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

// A row of topic icon colours, one tappable swatch per colour. The selection is the index into `colours`.
@interface TGTopicColourSwatchData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, assign) NSInteger selectedIndex;
@property (nonatomic, readonly, copy) NSArray *colours;
@property (nonatomic, readonly, copy) void (^changed)(NSInteger index);

+ (instancetype)dataWithSelectedIndex:(NSInteger)selectedIndex
							   colours:(NSArray *)colours
							   changed:(void (^)(NSInteger index))changed;

@end
