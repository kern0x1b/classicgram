#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGMessageInfoRatingData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) dispatch_block_t good;
@property (nonatomic, readonly, copy) dispatch_block_t bad;

+ (instancetype)dataWithTitle:(NSString *)title good:(dispatch_block_t)good bad:(dispatch_block_t)bad;
+ (instancetype)dataWithTitle:(NSString *)title changed:(void (^)(NSInteger value))changed;

@end
