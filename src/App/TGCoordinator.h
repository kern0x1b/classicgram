#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@protocol TGCoordinator <NSObject>

- (void)start;

@end

@interface TGCoordinator : NSObject <TGCoordinator>

@end

NS_ASSUME_NONNULL_END
