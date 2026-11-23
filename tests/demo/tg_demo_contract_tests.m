#import "tg_demo_tests.h"
#import "tg_demo_session.h"
#import "TDAnswer.h"
#import <Foundation/Foundation.h>
#import <string.h>

NSArray<NSDictionary *> *TGDemoContractCaseList(void);

static void TGDemoContractCheck(TGTestOutcome *outcome, BOOL condition, NSString *function, NSString *what) {
	outcome->checkCount++;
	if (!condition) {
		outcome->failureCount++;
		fprintf(stdout, "       %s: %s\n", function.UTF8String, what.UTF8String);
	}
}

static NSDictionary *TGDemoContractAnswer(TGDemoSession *session, NSDictionary *request) {
	NSData *json = [NSJSONSerialization dataWithJSONObject:request options:0 error:NULL];
	[session handleRequest:json];
	const char *text = [session nextWithTimeout:0];
	if (!text)
		return nil;
	return [NSJSONSerialization JSONObjectWithData:[NSData dataWithBytes:text length:strlen(text)] options:0 error:NULL];
}

static NSString *TGDemoContractClassName(NSString *function) {
	return [NSString stringWithFormat:@"TD%@%@", [function substringToIndex:1].uppercaseString, [function substringFromIndex:1]];
}

TGTestOutcome TGDemoContractEveryMockedOperation(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray<NSDictionary *> *cases = TGDemoContractCaseList();
	NSArray<NSString *> *mocked = TGDemoMockedFunctionNames();
	TGTestExpectEqualInteger(&outcome, cases.count, mocked.count, "every mocked operation has one contract case");
	TGTestExpectEqualInteger(&outcome, [NSSet setWithArray:mocked].count, mocked.count, "the mocked names are distinct");
	NSMutableSet<NSString *> *covered = [NSMutableSet set];
	for (NSDictionary *contract in cases) {
		NSString *function = contract[@"function"];
		[covered addObject:function];
		TGDemoSession *session = [[TGDemoSession alloc] init];
		NSMutableDictionary *request = [contract[@"request"] mutableCopy];
		request[@"@type"] = function;
		request[@"@extra"] = @"contract";
		NSDictionary *answer = TGDemoContractAnswer(session, request);
		TGDemoContractCheck(&outcome, answer != nil, function, @"the request has an answer");
		TGDemoContractCheck(&outcome, [answer[@"@extra"] isEqualToString:@"contract"], function, @"the answer echoes @extra");
		if ([contract[@"expect"] isEqualToString:@"error"]) {
			TGDemoContractCheck(&outcome, [answer[@"@type"] isEqualToString:@"error"], function, @"the answer is an error, as the write policy or the absent key requires");
			continue;
		}
		TGDemoContractCheck(&outcome, ![answer[@"@type"] isEqualToString:@"error"], function, @"the answer is not an error");
		id requestClass = NSClassFromString(TGDemoContractClassName(function));
		TGDemoContractCheck(&outcome, requestClass != nil, function, @"the request class exists");
		BOOL hasResultClass = [requestClass respondsToSelector:@selector(resultClass)];
		TGDemoContractCheck(&outcome, hasResultClass, function, @"the request class names its result class");
		if (!hasResultClass)
			continue;
		Class resultClass = [requestClass performSelector:@selector(resultClass)];
		TDError *error = nil;
		id decoded = TDDecodeAnswer(answer, resultClass, &error);
		TGDemoContractCheck(&outcome, decoded != nil && error == nil, function, @"the answer decodes to the result class");
	}
	TGDemoContractCheck(&outcome, covered.count == mocked.count, @"contract", @"the cases cover the mocked set exactly once");
	return outcome;
}

TGTestOutcome TGDemoUnmockedOperationsAnswer501(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray<NSString *> *mocked = TGDemoMockedFunctionNames();
	NSMutableSet<NSString *> *mockedSet = [NSMutableSet setWithArray:mocked];
	NSArray<NSString *> *all = TGDemoFunctionNames();
	TGTestExpectEqualInteger(&outcome, [NSSet setWithArray:all].count, all.count, "the function names are distinct");
	NSInteger unbound = 0;
	for (NSString *function in all) {
		if ([mockedSet containsObject:function])
			continue;
		unbound++;
		TGDemoSession *session = [[TGDemoSession alloc] init];
		NSDictionary *answer = TGDemoContractAnswer(session, @{@"@type": function, @"@extra": @"unbound"});
		TGDemoContractCheck(&outcome, [answer[@"@type"] isEqualToString:@"error"] && [answer[@"code"] integerValue] == 501, function, @"an unbound operation answers 501");
	}
	TGTestExpectEqualInteger(&outcome, unbound, all.count - mocked.count, "every other function is unbound");
	return outcome;
}
