#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableRankedBarData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *count;
@property (nonatomic, readonly, assign) double fraction;
@property (nonatomic, readonly, assign) int64_t userId;

+ (instancetype)dataWithName:(NSString *)name
					subtitle:(NSString *)subtitle
					   count:(NSString *)count
					fraction:(double)fraction
					  userId:(int64_t)userId;

@end
