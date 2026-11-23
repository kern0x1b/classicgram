#import "tg_demo_tests.h"
#import "tg_demo_typed.h"
#import "MANIFEST.h"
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

TGTestOutcome TGDemoContractEveryMockedOperation(void);
TGTestOutcome TGDemoUnmockedOperationsAnswer501(void);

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

NSArray<NSString *> *TGDemoScenarioLines(NSString *name);

static TGTestOutcome TGDemoMissingRequiredStringRaises(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *missing = nil;
	BOOL raised = NO;
	@try {
		TGDemoTD_formattedText(missing, @[]);
	} @catch (NSException *exception) {
		raised = [exception.name isEqualToString:NSInvalidArgumentException];
	}
	TGTestExpectTrue(&outcome, raised, "a builder given no value for a required string raises");
	return outcome;
}

static TGTestOutcome TGDemoWrongVariantRaises(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *wrong = TGDemoTD_ok();
	BOOL raised = NO;
	@try {
		TGDemoTD_messageText(wrong, nil, nil);
	} @catch (NSException *exception) {
		raised = [exception.name isEqualToString:NSInvalidArgumentException];
	}
	TGTestExpectTrue(&outcome, raised, "a builder given a value of another constructor raises");
	return outcome;
}

static TGTestOutcome TGDemoInt64FieldIsDecimalString(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	long long order = TGDemoManifestIdentities[0];
	NSDictionary *position = TGDemoTD_chatPosition(nil, order, NO, nil);
	NSString *decimal = [NSString stringWithFormat:@"%lld", order];
	TGTestExpectTrue(&outcome, [position[@"order"] isEqualToString:decimal], "an int64 field is written as a decimal string");
	return outcome;
}

static TGTestOutcome TGDemoRefusedWriteAnswers403(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *message = [NSJSONSerialization JSONObjectWithData:[TGDemoScenarioLines(@"messages").firstObject dataUsingEncoding:NSUTF8StringEncoding] options:0 error:NULL];
	void *client = td_json_client_create();
	TGDemoReceive(client, 0);
	NSString *request = [NSString stringWithFormat:@"{\"@type\":\"sendMessage\",\"@extra\":\"r9\",\"chat_id\":%@,\"input_message_content\":{\"@type\":\"inputMessageText\"}}", message[@"chat_id"]];
	td_json_client_send(client, request.UTF8String);
	NSDictionary *answer = TGDemoReceive(client, 0);
	TGTestExpectEqualInteger(&outcome, [answer[@"code"] integerValue], 403, "a refused write answers code 403");
	TGTestExpectTrue(&outcome, [answer[@"message"] isEqualToString:@"demo: read-only"], "the refusal names the write policy");
	TGTestExpectTrue(&outcome, [answer[@"@extra"] isEqualToString:@"r9"], "the refusal echoes the request's @extra");
	TGTestExpectTrue(&outcome, TGDemoReceive(client, 0) == nil, "a refused write queues no updates");
	td_json_client_destroy(client);
	return outcome;
}

const TGTestCaseEntry TGDemoCases[] = {
	{"demo_create_queues_the_parameters_request", TGDemoCreateQueuesTheParametersRequest},
	{"demo_unmocked_request_answers_501_with_extra", TGDemoUnmockedRequestAnswers501WithExtra},
	{"demo_request_without_type_answers_400", TGDemoRequestWithoutTypeAnswers400},
	{"demo_receive_blocks_for_the_timeout", TGDemoReceiveBlocksForTheTimeout},
	{"demo_execute_accepts_log_verbosity", TGDemoExecuteAcceptsLogVerbosity},
	{"demo_execute_refuses_other_requests", TGDemoExecuteRefusesOtherRequests},
	{"demo_missing_required_string_raises", TGDemoMissingRequiredStringRaises},
	{"demo_wrong_variant_raises", TGDemoWrongVariantRaises},
	{"demo_int64_field_is_decimal_string", TGDemoInt64FieldIsDecimalString},
	{"demo_refused_write_answers_403", TGDemoRefusedWriteAnswers403},
	{"demo_contract_every_mocked_operation", TGDemoContractEveryMockedOperation},
	{"demo_unmocked_operations_answer_501", TGDemoUnmockedOperationsAnswer501},
};

const size_t TGDemoCaseCount = sizeof(TGDemoCases) / sizeof(TGDemoCases[0]);
