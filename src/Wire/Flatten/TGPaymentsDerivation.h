#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDLabeledPricePart;
@class TDPaymentProvider;

NSString *TGPayDecimalAmount(long long minorUnitsAmount, NSString *_Nullable currencyCode);
NSString *TGPayShortType(NSString *_Nullable type, NSString *prefix);
NSString *TGPayHumanType(NSString *_Nullable shortType);
long long TGPayPartsTotal(NSArray<TDLabeledPricePart *> *_Nullable parts);
NSString *_Nullable TGPayHostedPageURL(TDPaymentProvider *_Nullable provider);

NS_ASSUME_NONNULL_END
