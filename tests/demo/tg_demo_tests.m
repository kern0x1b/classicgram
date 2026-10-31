#import "tg_demo_tests.h"
#import <Foundation/Foundation.h>
#import <string.h>
#import <stdlib.h>

void *td_json_client_create(void);
void td_json_client_send(void *client, const char *request);
const char *td_json_client_receive(void *client, double timeout);
void td_json_client_destroy(void *client);
const char *td_json_client_execute(void *client, const char *request);

static NSDictionary *TGDemoReceive(void *client, double timeout) {
	const char *text = td_json_client_receive(client, timeout);
	if (!text)
		return nil;
	NSData *data = [NSData dataWithBytes:text length:strlen(text)];
	return [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
}

static NSDictionary *TGDemoExecute(const char *request) {
	const char *text = td_json_client_execute(NULL, request);
	NSData *data = [NSData dataWithBytes:text length:strlen(text)];
	return [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
}

static TGTestOutcome TGDemoCreateQueuesTheParametersRequest(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	NSDictionary *update = TGDemoReceive(client, 0);
	TGTestExpectTrue(&outcome, [update[@"@type"] isEqualToString:@"updateAuthorizationState"],
		"the first update of a new client is updateAuthorizationState");
	TGTestExpectTrue(&outcome, [update[@"authorization_state"][@"@type"] isEqualToString:@"authorizationStateWaitTdlibParameters"],
		"the first state asks for the TDLib parameters");
	TGTestExpectTrue(&outcome, TGDemoReceive(client, 0) == nil, "nothing else is queued after the first update");
	td_json_client_destroy(client);
	return outcome;
}

static TGTestOutcome TGDemoUnmockedRequestAnswers501WithExtra(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoReceive(client, 0);
	td_json_client_send(client, "{\"@type\":\"logOut\",\"@extra\":\"r7\"}");
	NSDictionary *answer = TGDemoReceive(client, 0);
	TGTestExpectTrue(&outcome, [answer[@"@type"] isEqualToString:@"error"], "an unmocked request answers an error object");
	TGTestExpectEqualInteger(&outcome, [answer[@"code"] integerValue], 501, "an unmocked request answers code 501");
	TGTestExpectTrue(&outcome, [answer[@"message"] isEqualToString:@"demo: logOut is not mocked"],
		"the message names the unmocked request");
	TGTestExpectTrue(&outcome, [answer[@"@extra"] isEqualToString:@"r7"], "the answer echoes the request's @extra");
	td_json_client_destroy(client);
	return outcome;
}

static TGTestOutcome TGDemoRequestWithoutTypeAnswers400(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoReceive(client, 0);
	td_json_client_send(client, "[1,2]");
	NSDictionary *answer = TGDemoReceive(client, 0);
	TGTestExpectEqualInteger(&outcome, [answer[@"code"] integerValue], 400, "a request that is not a TDLib object answers code 400");
	td_json_client_destroy(client);
	return outcome;
}

static TGTestOutcome TGDemoReceiveBlocksForTheTimeout(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	void *client = td_json_client_create();
	TGDemoReceive(client, 0);
	CFAbsoluteTime start = CFAbsoluteTimeGetCurrent();
	const char *text = td_json_client_receive(client, 0.05);
	CFAbsoluteTime elapsed = CFAbsoluteTimeGetCurrent() - start;
	TGTestExpectTrue(&outcome, text == NULL, "receive returns NULL when nothing is queued");
	TGTestExpectTrue(&outcome, elapsed >= 0.04, "receive waits for its timeout before returning NULL");
	td_json_client_destroy(client);
	return outcome;
}

static TGTestOutcome TGDemoExecuteAcceptsLogVerbosity(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *answer = TGDemoExecute("{\"@type\":\"setLogVerbosityLevel\",\"new_verbosity_level\":1}");
	TGTestExpectTrue(&outcome, [answer[@"@type"] isEqualToString:@"ok"], "execute answers ok for setLogVerbosityLevel");
	return outcome;
}

static TGTestOutcome TGDemoExecuteRefusesOtherRequests(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *answer = TGDemoExecute("{\"@type\":\"getMe\"}");
	TGTestExpectEqualInteger(&outcome, [answer[@"code"] integerValue], 501, "execute answers 501 for an unmocked request");
	return outcome;
}

const TGTestCaseEntry TGDemoCases[] = {
	{"demo_create_queues_the_parameters_request", TGDemoCreateQueuesTheParametersRequest},
	{"demo_unmocked_request_answers_501_with_extra", TGDemoUnmockedRequestAnswers501WithExtra},
	{"demo_request_without_type_answers_400", TGDemoRequestWithoutTypeAnswers400},
	{"demo_receive_blocks_for_the_timeout", TGDemoReceiveBlocksForTheTimeout},
	{"demo_execute_accepts_log_verbosity", TGDemoExecuteAcceptsLogVerbosity},
	{"demo_execute_refuses_other_requests", TGDemoExecuteRefusesOtherRequests},
};

const size_t TGDemoCaseCount = sizeof(TGDemoCases) / sizeof(TGDemoCases[0]);
