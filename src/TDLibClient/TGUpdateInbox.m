#import "TGUpdateInbox.h"
#import "TGUpdateDecode.h"

const NSUInteger TGUpdateInboxBatchLimit = 48;
const NSUInteger TGUpdateInboxHighWater = 512;

@implementation TGUpdateInbox {
	NSMutableArray<TGInboxItem *> *_items;
	NSLock *_lock;
	BOOL _scheduled;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_items = [NSMutableArray array];
		_lock = [[NSLock alloc] init];
	}
	return self;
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

- (NSArray<TGInboxItem *> *)takeBatch:(BOOL *)more {
	NSArray<TGInboxItem *> *batch = nil;
	[_lock lock];
	NSInteger take = MIN(_items.count, TGUpdateInboxBatchLimit);
	if (take) {
		batch = [_items subarrayWithRange:NSMakeRange(0, take)];
		[_items removeObjectsInRange:NSMakeRange(0, take)];
	}
	*more = _items.count > 0;
	if (!*more)
		_scheduled = NO;
	[_lock unlock];
	return batch;
}

- (void)clear {
	[_lock lock];
	[_items removeAllObjects];
	[_lock unlock];
}

- (void)clearAndResetScheduling {
	[_lock lock];
	[_items removeAllObjects];
	_scheduled = NO;
	[_lock unlock];
}

@end
