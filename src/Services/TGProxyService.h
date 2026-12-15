#import <Foundation/Foundation.h>

@class TDAddedProxy;
@class TDError;
@class TDProxy;

@interface TGProxyService : NSObject

+ (void)storeProxy:(TDProxy *)proxy existingId:(NSInteger)existingId completion:(void (^)(TDAddedProxy *stored, TDError *error))completion;

@end

#import "TGProxyService+Facade.h"
