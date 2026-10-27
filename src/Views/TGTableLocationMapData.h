#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableLocationMapData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, assign) double latitude;
@property (nonatomic, readonly, assign) double longitude;

+ (instancetype)dataWithLatitude:(double)latitude longitude:(double)longitude;

@end
