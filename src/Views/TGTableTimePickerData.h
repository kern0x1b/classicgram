#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableTimePickerData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, assign) NSInteger minute;
@property (nonatomic, readonly, copy) void (^changed)(NSInteger minute);

+ (instancetype)dataWithMinute:(NSInteger)minute changed:(void (^)(NSInteger minute))changed;

@end
