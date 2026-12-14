#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableChartData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSArray *points;
@property (nonatomic, readonly, copy) NSString *leftDate;
@property (nonatomic, readonly, copy) NSString *rightDate;
@property (nonatomic, readonly, assign) CGFloat inset;

+ (instancetype)dataWithPoints:(NSArray *)points leftDate:(NSString *)leftDate rightDate:(NSString *)rightDate;
+ (instancetype)dataWithPoints:(NSArray *)points leftDate:(NSString *)leftDate rightDate:(NSString *)rightDate inset:(CGFloat)inset;

@end
