#import <Foundation/Foundation.h>

@class TDError;

@interface TGCallRatingSubmission : NSObject

+ (void)submitForCallId:(int32_t)callId
			   duration:(NSInteger)duration
				  stars:(NSInteger)stars
			   problems:(NSArray *)problems
				comment:(NSString *)comment
			 completion:(void (^)(TDError *error))completion;

@end
