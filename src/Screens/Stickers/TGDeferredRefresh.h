#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^TGDeferredRefreshSchedule)(dispatch_block_t work);

@interface TGDeferredRefresh : NSObject

- (instancetype)initWithSchedule:(TGDeferredRefreshSchedule)schedule action:(dispatch_block_t)action;
- (void)request;
- (void)cancel;

@end

NS_ASSUME_NONNULL_END
