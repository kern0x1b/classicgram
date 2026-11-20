#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableColourSwatchData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, assign) NSInteger selectedColourId;
@property (nonatomic, readonly, copy) NSArray *colours;
@property (nonatomic, readonly, copy) void (^choose)(NSInteger colourId);

+ (instancetype)dataWithSelectedColourId:(NSInteger)selectedColourId
								  colours:(NSArray *)colours
								   choose:(void (^)(NSInteger colourId))choose;

+ (instancetype)dataWithSelectedColourId:(NSInteger)selectedColourId
								  colours:(NSArray *)colours
								  changed:(void (^)(NSInteger colourId))changed;

@end
