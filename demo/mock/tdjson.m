#import "tg_demo_session.h"
#import <string.h>

#define DEMO_EXPORT __attribute__((visibility("default")))

static NSData *TGDemoExecuted;

DEMO_EXPORT void *td_json_client_create(void) {
	TGDemoSession *session = [[TGDemoSession alloc] init];
	[session enqueue:@{@"@type": @"updateAuthorizationState", @"authorization_state": @{@"@type": @"authorizationStateWaitTdlibParameters"}}];
	return (__bridge_retained void *)session;
}

DEMO_EXPORT void td_json_client_send(void *client, const char *request) {
	[(__bridge TGDemoSession *)client handleRequest:[NSData dataWithBytes:request length:strlen(request)]];
}

DEMO_EXPORT const char *td_json_client_receive(void *client, double timeout) {
	return [(__bridge TGDemoSession *)client nextWithTimeout:timeout];
}

DEMO_EXPORT void td_json_client_destroy(void *client) {
	__unused TGDemoSession *released = (__bridge_transfer TGDemoSession *)client;
}

DEMO_EXPORT const char *td_json_client_execute(__unused void *client, const char *request) {
	NSDictionary *object = [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:request length:strlen(request)] options:0 error:NULL];
	NSString *type = [object isKindOfClass:NSDictionary.class] ? object[@"@type"] : nil;
	NSDictionary *answer = [type isEqualToString:@"setLogVerbosityLevel"] ? @{@"@type": @"ok"}
		: TGDemoError(501, [NSString stringWithFormat:@"demo: %@ is not mocked", type ?: @"request"]);
	NSMutableData *data = [[NSJSONSerialization dataWithJSONObject:answer options:0 error:NULL] mutableCopy];
	[data appendBytes:"\0" length:1];
	TGDemoExecuted = data;
	return (const char *)TGDemoExecuted.bytes;
}
