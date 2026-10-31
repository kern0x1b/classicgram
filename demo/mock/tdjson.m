#import <Foundation/Foundation.h>
#import <string.h>

#define DEMO_EXPORT __attribute__((visibility("default")))

NSArray<NSString *> *TGDemoScenarioLines(NSString *name);

@class DemoTDJsonClient;

typedef NSDictionary *(^DemoHandler)(DemoTDJsonClient *client, NSDictionary *request);

static NSDictionary *DemoErrorObject(NSInteger code, NSString *message) {
	return @{@"@type": @"error", @"code": @(code), @"message": message};
}

static NSDictionary<NSString *, DemoHandler> *DemoHandlers(void) {
	static NSDictionary<NSString *, DemoHandler> *handlers;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		handlers = @{};
	});
	return handlers;
}

static NSDictionary *DemoAnswer(DemoTDJsonClient *client, NSDictionary *request, NSString *type) {
	DemoHandler handler = DemoHandlers()[type];
	NSDictionary *answer = handler ? handler(client, request) : nil;
	if (answer)
		return answer;
	NSLog(@"demo: %@ is not mocked", type);
	return DemoErrorObject(501, [NSString stringWithFormat:@"demo: %@ is not mocked", type]);
}

@interface DemoTDJsonClient : NSObject
- (void)enqueue:(NSDictionary *)object;
- (void)handleRequest:(NSData *)json;
- (const char *)nextWithTimeout:(double)timeout;
@end

@implementation DemoTDJsonClient {
	NSMutableArray<NSData *> *_queue;
	NSCondition *_condition;
	NSData *_returned;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_queue = [NSMutableArray array];
		_condition = [[NSCondition alloc] init];
	}
	return self;
}

- (void)enqueue:(NSDictionary *)object {
	NSData *json = [NSJSONSerialization dataWithJSONObject:object options:0 error:NULL];
	if (!json)
		json = [NSJSONSerialization dataWithJSONObject:DemoErrorObject(500, @"demo: answer could not be encoded") options:0 error:NULL];
	NSMutableData *data = [json mutableCopy];
	[data appendBytes:"\0" length:1];
	[_condition lock];
	[_queue addObject:data];
	[_condition signal];
	[_condition unlock];
}

- (void)handleRequest:(NSData *)json {
	NSDictionary *request = [NSJSONSerialization JSONObjectWithData:json options:0 error:NULL];
	NSString *type = [request isKindOfClass:NSDictionary.class] ? request[@"@type"] : nil;
	if (![type isKindOfClass:NSString.class]) {
		[self enqueue:DemoErrorObject(400, @"demo: request is not a TDLib object with an @type")];
		return;
	}
	NSMutableDictionary *answer = [DemoAnswer(self, request, type) mutableCopy];
	if (request[@"@extra"])
		answer[@"@extra"] = request[@"@extra"];
	[self enqueue:answer];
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

static NSData *DemoExecuted;

DEMO_EXPORT void *td_json_client_create(void) {
	DemoTDJsonClient *client = [[DemoTDJsonClient alloc] init];
	[client enqueue:@{@"@type": @"updateAuthorizationState", @"authorization_state": @{@"@type": @"authorizationStateWaitTdlibParameters"}}];
	return (__bridge_retained void *)client;
}

DEMO_EXPORT void td_json_client_send(void *client, const char *request) {
	[(__bridge DemoTDJsonClient *)client handleRequest:[NSData dataWithBytes:request length:strlen(request)]];
}

DEMO_EXPORT const char *td_json_client_receive(void *client, double timeout) {
	return [(__bridge DemoTDJsonClient *)client nextWithTimeout:timeout];
}

DEMO_EXPORT void td_json_client_destroy(void *client) {
	__unused DemoTDJsonClient *released = (__bridge_transfer DemoTDJsonClient *)client;
}

DEMO_EXPORT const char *td_json_client_execute(__unused void *client, const char *request) {
	NSDictionary *object = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:request length:strlen(request)] options:0 error:NULL];
	NSString *type = [object isKindOfClass:NSDictionary.class] ? object[@"@type"] : nil;
	NSDictionary *answer = [type isEqualToString:@"setLogVerbosityLevel"] ? @{@"@type": @"ok"}
		: DemoErrorObject(501, [NSString stringWithFormat:@"demo: %@ is not mocked", type ?: @"request"]);
	NSMutableData *data = [[NSJSONSerialization dataWithJSONObject:answer options:0 error:NULL] mutableCopy];
	[data appendBytes:"\0" length:1];
	DemoExecuted = data;
	return (const char *)data.bytes;
}
