#import <Foundation/Foundation.h>

@class TDBusinessOpeningHours;

NS_ASSUME_NONNULL_BEGIN

@interface TGBusinessOpeningDay : NSObject

@property (nonatomic, assign) BOOL open;
@property (nonatomic, assign) NSInteger startMinute;
@property (nonatomic, assign) NSInteger endMinute;
@property (nonatomic, assign) NSInteger intervalCount;

+ (NSMutableArray<TGBusinessOpeningDay *> *)weekFromOpeningHours:(nullable TDBusinessOpeningHours *)hours;
+ (BOOL)weekHasComplexSchedule:(NSArray<TGBusinessOpeningDay *> *)days;
+ (nullable TDBusinessOpeningHours *)openingHoursFromWeek:(NSArray<TGBusinessOpeningDay *> *)days timeZoneId:(NSString *)timeZoneId;

@end

NS_ASSUME_NONNULL_END
