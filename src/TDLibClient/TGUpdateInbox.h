#import <Foundation/Foundation.h>

@class TGInboxItem;

NS_ASSUME_NONNULL_BEGIN

extern const NSUInteger TGUpdateInboxBatchLimit;
extern const NSUInteger TGUpdateInboxHighWater;

@interface TGUpdateInbox : NSObject

- (BOOL)enqueue:(NSDictionary *)update depth:(NSInteger *)depth;
- (BOOL)enqueue:(NSDictionary *)update
	  following:(NSDictionary *_Nullable (^)(void))following
		  depth:(NSInteger *)depth;
- (nullable NSMutableArray<TGInboxItem *> *)takeBatch:(BOOL *)more;
- (void)discardBatch:(nullable NSMutableArray<TGInboxItem *> *)batch;
- (void)clear;
- (void)clearAndResetScheduling;
// Waits until a drain makes room below the high-water mark, or until the deadline passes.
// Returns whether the inbox is below the mark when it returns.
- (BOOL)waitUntilBelowHighWaterBefore:(NSDate *)deadline;

@end

NS_ASSUME_NONNULL_END
