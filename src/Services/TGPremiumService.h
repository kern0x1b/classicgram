#import <Foundation/Foundation.h>

@class TDError;
@class TDMessage;
@class TDOptionValueInteger;
@class TDPremiumFeature;
@class TDPremiumLimit;

@interface TGPremiumService : NSObject

+ (void)giftCodeMessagesWithCompletion:(void (^)(NSArray<TDMessage *> *_Nullable messages, TDError *_Nullable error))completion;
+ (void)premiumUploadLimitAndStarCountWithCompletion:(void (^)(TDOptionValueInteger *_Nullable maxUploadFileSize, TDOptionValueInteger *_Nullable starCount, TDError *_Nullable error))completion;
+ (void)premiumLimitsWithCompletion:(void (^)(NSArray<TDPremiumLimit *> *_Nullable limits, TDError *_Nullable error))completion;
+ (void)premiumFeaturesWithCompletion:(void (^)(NSArray<TDPremiumFeature *> *_Nullable features, TDError *_Nullable error))completion;

@end

#import "TGPremiumService+Facade.h"
