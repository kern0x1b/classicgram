#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableTopicColourSwatchData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, assign) NSInteger selectedIndex;
@property (nonatomic, readonly, copy) NSArray *colours;
@property (nonatomic, readonly, copy) void (^changed)(NSInteger index);

+ (instancetype)dataWithSelectedIndex:(NSInteger)selectedIndex
							   colours:(NSArray *)colours
							   changed:(void (^)(NSInteger index))changed;

@end
