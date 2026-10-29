#import <Foundation/Foundation.h>

@class TGBusinessOpeningDay;

NS_ASSUME_NONNULL_BEGIN

BOOL TGBusinessIsOpenAt(NSArray<TGBusinessOpeningDay *> *days, NSInteger weekday, NSInteger minuteOfDay);

NSString *_Nullable TGBusinessDayIntervalText(NSArray<TGBusinessOpeningDay *> *days, NSInteger weekday);

NS_ASSUME_NONNULL_END
