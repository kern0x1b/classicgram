#import "tg_demo_session.h"
#import "tg_demo_store.h"

static NSDictionary *TGDemoAnswer(TGDemoSession *session, NSDictionary *request, NSString *type) {
	TGDemoHandler handler = TGDemoHandlers()[type];
	NSDictionary *answer = handler ? handler(session, request) : nil;
	if (answer)
		return answer;
	NSLog(@"demo: %@ is not mocked", type);
	return TGDemoError(501, [NSString stringWithFormat:@"demo: %@ is not mocked", type]);
}

@implementation TGDemoSession {
	NSMutableArray<NSData *> *_queue;
	NSMutableArray<NSDictionary *> *_afterAnswer;
	NSCondition *_condition;
	NSLock *_requests;
	NSData *_returned;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_store = [[TGDemoStore alloc] init];
		_queue = [NSMutableArray array];
		_afterAnswer = [NSMutableArray array];
		_condition = [[NSCondition alloc] init];
		_requests = [[NSLock alloc] init];
	}
	return self;
}

- (void)enqueue:(NSDictionary *)object {
	NSData *json = [NSJSONSerialization dataWithJSONObject:object options:0 error:NULL];
	if (!json)
		json = [NSJSONSerialization dataWithJSONObject:TGDemoError(500, @"demo: answer could not be encoded") options:0 error:NULL];
	NSMutableData *data = [json mutableCopy];
	[data appendBytes:"\0" length:1];
	[_condition lock];
	[_queue addObject:data];
	[_condition signal];
	[_condition unlock];
}

- (void)enqueueAfterAnswer:(NSDictionary *)object {
	[_afterAnswer addObject:object];
}

- (void)handleRequest:(NSData *)json {
	[_requests lock];
	NSDictionary *request = [NSJSONSerialization JSONObjectWithData:json options:0 error:NULL];
	NSString *type = [request isKindOfClass:NSDictionary.class] ? request[@"@type"] : nil;
	if (![type isKindOfClass:NSString.class]) {
		[self enqueue:TGDemoError(400, @"demo: request is not a TDLib object with an @type")];
	} else {
		NSDictionary *answered;
		@try {
			answered = TGDemoAnswer(self, request, type);
		} @catch (NSException *exception) {
			[_afterAnswer removeAllObjects];
			NSLog(@"demo: %@ failed: %@", type, exception.reason);
			answered = TGDemoError(500, [NSString stringWithFormat:@"demo: %@ failed: %@: %@", type, exception.name, exception.reason]);
		}
		NSMutableDictionary *answer = [answered mutableCopy];
		if (request[@"@extra"])
			answer[@"@extra"] = request[@"@extra"];
		[self enqueue:answer];
		for (NSDictionary *update in _afterAnswer)
			[self enqueue:update];
		[_afterAnswer removeAllObjects];
	}
	[_requests unlock];
}

- (const char *)nextWithTimeout:(double)timeout {
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:timeout];
	[_condition lock];
	while (_queue.count == 0 && [_condition waitUntilDate:deadline]) {
	}
	_returned = _queue.firstObject;
	if (_returned)
		[_queue removeObjectAtIndex:0];
	[_condition unlock];
	return (const char *)_returned.bytes;
}

@end
