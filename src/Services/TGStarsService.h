#import <Foundation/Foundation.h>

@class TDConnectedAffiliateProgram;
@class TDError;

@interface TGStarsService : NSObject

+ (void)disconnectAffiliateProgramWithUrl:(NSString *)url completion:(void (^)(TDConnectedAffiliateProgram *_Nullable result, TDError *_Nullable error))completion;
+ (void)connectAffiliateProgramForBotWithUserId:(int64_t)botUserId completion:(void (^)(TDConnectedAffiliateProgram *_Nullable result, TDError *_Nullable error))completion;

@end

#import "TGStarsService+Facade.h"
