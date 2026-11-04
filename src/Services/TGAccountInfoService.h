#import <Foundation/Foundation.h>

@class TDError;
@class TDPhoneNumberInfo;
@class TDUser;

@interface TGAccountInfoService : NSObject

+ (void)accountWithPhoneDetailsWithCompletion:(void (^)(TDUser *_Nullable user, TDPhoneNumberInfo *_Nullable phoneInfo, TDError *_Nullable error))completion;

+ (void)callingCodePrefillWithCompletion:(void (^)(NSString *_Nullable prefill, TDError *_Nullable error))completion;

@end

#import "TGAccountInfoService+Facade.h"
