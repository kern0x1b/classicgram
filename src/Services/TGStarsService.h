#import <Foundation/Foundation.h>

@class TDConnectedAffiliateProgram;
@class TDConnectedAffiliatePrograms;
@class TDError;
@class TDFoundAffiliatePrograms;

@interface TGStarsService : NSObject

+ (void)disconnectAffiliateProgramWithUrl:(NSString *)url completion:(void (^)(TDConnectedAffiliateProgram *_Nullable result, TDError *_Nullable error))completion;
+ (void)connectAffiliateProgramForBotWithUserId:(int64_t)botUserId completion:(void (^)(TDConnectedAffiliateProgram *_Nullable result, TDError *_Nullable error))completion;
+ (void)connectedAffiliateProgramsWithCompletion:(void (^)(TDConnectedAffiliatePrograms *_Nullable result, TDError *_Nullable error))completion;
+ (void)suggestedAffiliateProgramsWithCompletion:(void (^)(TDFoundAffiliatePrograms *_Nullable result, TDError *_Nullable error))completion;
+ (void)clearSavedPaymentInfoWithCompletion:(void (^)(TDError *_Nullable error))completion;

@end

#import "TGStarsService+Facade.h"
