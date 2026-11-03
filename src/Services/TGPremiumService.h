#import <Foundation/Foundation.h>

@class TDError;
@class TDOptionValueInteger;
@class TDPremiumFeature;
@class TDPremiumLimit;

@interface TGPremiumService : NSObject

+ (void)premiumUploadLimitAndStarCountWithCompletion:(void (^)(TDOptionValueInteger *_Nullable maxUploadFileSize, TDOptionValueInteger *_Nullable starCount, TDError *_Nullable error))completion;
+ (void)premiumLimitsWithCompletion:(void (^)(NSArray<TDPremiumLimit *> *_Nullable limits, TDError *_Nullable error))completion;
+ (void)premiumFeaturesWithCompletion:(void (^)(NSArray<TDPremiumFeature *> *_Nullable features, TDError *_Nullable error))completion;

@end

#import "TGPremiumService+Facade.h"
