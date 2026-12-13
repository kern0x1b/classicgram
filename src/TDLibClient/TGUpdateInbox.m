#import "TGUpdateInbox.h"
#import "TGUpdateDecode.h"

const NSUInteger TGUpdateInboxBatchLimit = 48;
const NSUInteger TGUpdateInboxHighWater = 512;

// The lock is a condition so that a receive thread stalled on a full inbox wakes when a drain makes room.
@implementation TGUpdateInbox {
	NSMutableArray<TGInboxItem *> *_items;
	NSCondition *_lock;
	BOOL _scheduled;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_items = [NSMutableArray array];
		_lock = [[NSCondition alloc] init];
	}
	return self;
}

- (BOOL)waitUntilBelowHighWaterBefore:(NSDate *)deadline {
	[_lock lock];
	while (_items.count >= TGUpdateInboxHighWater) {
		if (![_lock waitUntilDate:deadline])
			break;
	}
	BOOL below = _items.count < TGUpdateInboxHighWater;
	[_lock unlock];
	return below;
}

- (BOOL)enqueue:(NSDictionary *)update depth:(NSInteger *)depth {
	TGInboxItem *item = TGPrepareInboxItem(update);
	BOOL schedule = NO;
	[_lock lock];
	[_items addObject:item];
	*depth = _items.count;
	if (!_scheduled) {
		_scheduled = YES;
		schedule = YES;
	}
	[_lock unlock];
	return schedule;
}

- (BOOL)enqueue:(NSDictionary *)update
	  following:(NSDictionary *_Nullable (^)(void))following
		  depth:(NSInteger *)depth {
	BOOL schedule = [self enqueue:update depth:depth];
	BOOL waiting = YES;
	while (waiting && *depth < (NSInteger)TGUpdateInboxHighWater) {
		@autoreleasepool {
			NSDictionary *next = following();
			waiting = next != nil;
			if (next && [self enqueue:next depth:depth])
				schedule = YES;
		}
	}
	return schedule;
}

- (NSMutableArray<TGInboxItem *> *)takeBatch:(BOOL *)more {
	NSMutableArray<TGInboxItem *> *batch = nil;
	[_lock lock];
	NSInteger take = MIN(_items.count, TGUpdateInboxBatchLimit);
	if (take) {
		batch = [[NSMutableArray alloc] initWithCapacity:take];
		for (NSInteger index = 0; index < take; index++)
			[batch addObject:_items[index]];
		[_items removeObjectsInRange:NSMakeRange(0, take)];
	}
	*more = _items.count > 0;
	if (!*more)
		_scheduled = NO;
	if (_items.count < TGUpdateInboxHighWater)
		[_lock broadcast];
	[_lock unlock];
	return batch;
}

- (void)discardBatch:(NSMutableArray<TGInboxItem *> *)batch {
	if (!batch.count)
		return;
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
		[batch removeAllObjects];
	});
}

- (void)clear {
	[_lock lock];
	[_items removeAllObjects];
	[_lock broadcast];
	[_lock unlock];
}

- (void)clearAndResetScheduling {
	[_lock lock];
	[_items removeAllObjects];
	_scheduled = NO;
	[_lock broadcast];
	[_lock unlock];
}

@end
