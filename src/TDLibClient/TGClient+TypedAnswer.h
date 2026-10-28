#import "TGClient.h"
#import "TDAnswer.h"

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (TypedAnswer)

- (void)sendFunction:(TDFunction *)function typedCompletion:(nullable TDAnswerCompletion)completion;
- (void)sendFunction:(TDFunction *)function
			deadline:(NSTimeInterval)deadline
	 typedCompletion:(nullable TDAnswerCompletion)completion;

@end

NS_ASSUME_NONNULL_END
