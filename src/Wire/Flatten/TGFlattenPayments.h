#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

long long TGPayStars(id _Nullable starAmount);
NSString *TGPayDecimalAmount(long long minorUnitsAmount, NSString * _Nullable currencyCode);
NSString *TGPayShortType(NSString * _Nullable type, NSString *prefix);
NSString *TGPayHumanType(NSString * _Nullable shortType);

NS_ASSUME_NONNULL_END
