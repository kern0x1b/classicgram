#import "TGClient+TypedAnswer.h"
#import "TDObject.h"
#import "TGClient+Private.h"

@implementation TGClient (TypedAnswer)

- (void)sendFunction:(TDFunction *)function typedCompletion:(TDAnswerCompletion)completion {
	if (!completion) {
		[self sendFunction:function completion:nil];
		return;
	}
	Class resultClass = [[function class] resultClass];
	[self sendFunction:function completion:^(NSDictionary *answer) {
		TDDeliverAnswer(answer, resultClass, completion);
	}];
}

- (void)sendFunction:(TDFunction *)function deadline:(NSTimeInterval)deadline typedCompletion:(TDAnswerCompletion)completion {
	if (!completion) {
		[self request:[function jsonRepresentation] deadline:deadline completion:nil];
		return;
	}
	Class resultClass = [[function class] resultClass];
	[self request:[function jsonRepresentation] deadline:deadline completion:^(NSDictionary *answer) {
		TDDeliverAnswer(answer, resultClass, completion);
	}];
}

@end
