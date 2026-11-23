#import "TDAnswer.h"
#import "TDObject.h"
#import "TDError.h"
#import "TDStrictDecode.h"
#import "TGDecodeFault.h"
#import "TGPerfSlow.h"

static dispatch_queue_t TDAnswerDecodeQueue(void) {
	static dispatch_queue_t queue = NULL;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		queue = dispatch_queue_create("TDAnswerDecode", DISPATCH_QUEUE_SERIAL);
	});
	return queue;
}

id TDDecodeAnswer(NSDictionary *json, Class resultClass, TDError **error) {
	BOOL isError = [json isKindOfClass:NSDictionary.class] && [json[@"@type"] isEqual:@"error"];
	Class target = isError ? TDError.class : resultClass;
	TDError *decodeError = nil;
	id answer = [target objectWithJSON:json error:&decodeError];
	if (answer && isError) {
		*error = answer;
		return nil;
	}
	if (answer)
		return answer;
	[TGDecodeFault reportTypeName:NSStringFromClass(target) source:TGDecodeSourceAnswer reason:decodeError.message ?: @"no reason"];
	*error = decodeError;
	return nil;
}

void TDDeliverAnswer(NSDictionary *json, Class resultClass, TDAnswerCompletion completion) {
	if (!completion)
		return;
	dispatch_async(TDAnswerDecodeQueue(), ^{
		@autoreleasepool {
			TDError *error = nil;
			id result = TDDecodeAnswer(json, resultClass, &error);
			dispatch_async(dispatch_get_main_queue(), ^{
				NSTimeInterval slowStart = TGPerfSlowBegin();
				completion(result, error);
				TGPerfSlowFinish(([NSString stringWithFormat:@"answer %@", resultClass ?: @"?"]), slowStart);
			});
		}
	});
}
