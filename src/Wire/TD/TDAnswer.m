#import "TDAnswer.h"
#import "TDObject.h"
#import "TDError.h"

static const int32_t TDAnswerUnexpectedCode = 500;

static dispatch_queue_t TDAnswerDecodeQueue(void) {
	static dispatch_queue_t queue = NULL;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		queue = dispatch_queue_create("TDAnswerDecode", DISPATCH_QUEUE_SERIAL);
	});
	return queue;
}

static TDError *TDAnswerUnexpected(NSString *typeName) {
	NSString *message = typeName ? [@"unexpected answer " stringByAppendingString:typeName] : @"unexpected answer";
	return [[TDError alloc] initWithCode:TDAnswerUnexpectedCode message:message];
}

id TDDecodeAnswer(NSDictionary *json, Class resultClass, TDError **error) {
	NSString *typeName = [json isKindOfClass:NSDictionary.class] ? json[@"@type"] : nil;
	if (![typeName isKindOfClass:NSString.class])
		typeName = nil;
	if ([typeName isEqualToString:@"error"]) {
		*error = [TDError objectWithJSON:json] ?: TDAnswerUnexpected(typeName);
		return nil;
	}
	TDObject *answer = [resultClass objectWithJSON:json];
	if (answer && !answer.isUnknown)
		return answer;
	*error = TDAnswerUnexpected(typeName);
	return nil;
}

void TDDeliverAnswer(NSDictionary *json, Class resultClass, TDAnswerCompletion completion) {
	dispatch_async(TDAnswerDecodeQueue(), ^{
		@autoreleasepool {
			TDError *error = nil;
			id result = TDDecodeAnswer(json, resultClass, &error);
			dispatch_async(dispatch_get_main_queue(), ^{
				completion(result, error);
			});
		}
	});
}
