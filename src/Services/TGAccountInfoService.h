#import <Foundation/Foundation.h>

@class TDError;

@interface TGAccountInfoService : NSObject

+ (void)accountInfoWithCompletion:(void (^)(NSDictionary *info, TDError *error))completion;

+ (BOOL)isPremiumAccount;

@end
