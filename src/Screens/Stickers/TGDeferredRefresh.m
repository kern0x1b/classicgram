#import "TGDeferredRefresh.h"

@implementation TGDeferredRefresh {
	TGDeferredRefreshSchedule _schedule;
	dispatch_block_t _action;
	BOOL _pending;
}

- (instancetype)initWithSchedule:(TGDeferredRefreshSchedule)schedule action:(dispatch_block_t)action {
	self = [super init];
	if (self) {
		_schedule = [schedule copy];
		_action = [action copy];
	}
	return self;
}

- (void)request {
	if (_pending)
		return;
	_pending = YES;
	__weak typeof(self) weakSelf = self;
	_schedule(^{
		[weakSelf run];
	});
}

- (void)cancel {
	_pending = NO;
}

- (void)run {
	if (!_pending)
		return;
	_pending = NO;
	_action();
}

@end
