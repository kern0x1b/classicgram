#import <Foundation/Foundation.h>

@class TGInboxItem;

NS_ASSUME_NONNULL_BEGIN

extern const NSUInteger TGUpdateInboxBatchLimit;
extern const NSUInteger TGUpdateInboxHighWater;

@interface TGUpdateInbox : NSObject

- (BOOL)enqueue:(NSDictionary *)update depth:(NSInteger *)depth;
- (nullable NSArray<TGInboxItem *> *)takeBatch:(BOOL *)more;
- (void)clear;
- (void)clearAndResetScheduling;

@end

NS_ASSUME_NONNULL_END
