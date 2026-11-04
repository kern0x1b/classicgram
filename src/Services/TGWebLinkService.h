#import <Foundation/Foundation.h>

@class TDError;

@interface TGWebLinkService : NSObject

+ (void)publicLinkForUsername:(NSString *)username completion:(void (^)(NSString *_Nullable link, TDError *_Nullable error))completion;

@end

#import "TGWebLinkService+Facade.h"
