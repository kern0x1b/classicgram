#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableChartData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSArray *points;
@property (nonatomic, readonly, copy) NSString *leftDate;
@property (nonatomic, readonly, copy) NSString *rightDate;

+ (instancetype)dataWithPoints:(NSArray *)points leftDate:(NSString *)leftDate rightDate:(NSString *)rightDate;

@end
