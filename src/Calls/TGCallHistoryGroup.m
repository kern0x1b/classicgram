#import "TGCallHistoryGroup.h"
#import "TGCallHistoryItem.h"

@implementation TGCallHistoryGroup {
	NSMutableArray<TGCallHistoryItem *> *_mutableCalls;
}

- (instancetype)initWithFirstCall:(TGCallHistoryItem *)call {
	self = [super init];
	if (self) {
		_mutableCalls = [NSMutableArray arrayWithObject:call];
		_name = call.name;
	}
	return self;
}

- (NSArray<TGCallHistoryItem *> *)calls {
	return _mutableCalls;
}

- (TGCallHistoryItem *)newest {
	return _mutableCalls.firstObject;
}

- (int64_t)userId {
	return self.newest.userId;
}

- (int64_t)chatId {
	return self.newest.chatId;
}

- (BOOL)continuesWithItem:(TGCallHistoryItem *)call {
	TGCallHistoryItem *newest = self.newest;
	return newest.userId == call.userId &&
			newest.missed == call.missed &&
			newest.declined == call.declined &&
			newest.outgoing == call.outgoing;
}

- (void)appendItem:(TGCallHistoryItem *)call {
	[_mutableCalls addObject:call];
}

@end
