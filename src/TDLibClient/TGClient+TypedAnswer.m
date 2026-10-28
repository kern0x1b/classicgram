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

@end
