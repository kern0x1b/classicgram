#import <Foundation/Foundation.h>

@class TDError;

@interface TGSearchService : NSObject

+ (void)clearRecentTagsWithCompletion:(void (^)(TDError *_Nullable error))completion;

@end

#import "TGSearchService+Facade.h"
