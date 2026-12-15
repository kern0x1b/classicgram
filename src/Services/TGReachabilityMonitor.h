#import <Foundation/Foundation.h>
#import "TGReachabilityFlagsKind.h"

NS_ASSUME_NONNULL_BEGIN

@interface TGReachabilityMonitor : NSObject

+ (instancetype)shared;

@property (nonatomic, assign, readonly) TDNetworkTypeKind currentNetworkTypeKind;

- (void)start;

@end

NS_ASSUME_NONNULL_END
