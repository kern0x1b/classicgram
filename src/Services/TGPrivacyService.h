#import <Foundation/Foundation.h>

@class TDError;

@interface TGPrivacyService : NSObject

+ (void)setDefaultAutoDeleteTime:(NSInteger)seconds completion:(void (^)(TDError *_Nullable error))completion;


+ (void)setIgnoresSensitiveContentRestrictions:(BOOL)on;

@end

#import "TGPrivacyService+Facade.h"
