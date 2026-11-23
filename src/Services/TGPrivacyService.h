#import <Foundation/Foundation.h>

@class TDError;

@interface TGPrivacyService : NSObject

+ (void)setDefaultAutoDeleteTime:(NSInteger)seconds completion:(void (^)(TDError *_Nullable error))completion;

@end

#import "TGPrivacyService+Facade.h"
