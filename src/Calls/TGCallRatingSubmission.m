#import "TGCallRatingSubmission.h"

#import "TDLib.h"
#import "TGCall.h"
#import "TGCallProblem.h"
#import "TGCallService.h"

static const NSInteger kDebugInformationMaxStars = 3;

@implementation TGCallRatingSubmission

+ (NSString *)debugInformationForCallId:(int32_t)callId
							   duration:(NSInteger)duration
								  stars:(NSInteger)stars
							   problems:(NSArray *)problems {
	NSMutableString *info = [NSMutableString string];
	[info appendFormat:@"call_id=%d\n", (int)callId];
	[info appendFormat:@"direction=%@\n", [TGCall shared].outgoing ? @"outgoing" : @"incoming"];
	[info appendFormat:@"duration_seconds=%ld\n", (long)duration];
	[info appendFormat:@"end_reason=%ld\n", (long)[TGCall shared].endReason];
	if ([TGCall shared].endErrorMessage.length)
		[info appendFormat:@"end_error=%@\n", [TGCall shared].endErrorMessage];
	[info appendFormat:@"rating=%ld\n", (long)stars];
	NSMutableArray *names = [NSMutableArray array];
	for (NSNumber *kind in problems)
		[names addObject:TGCallProblemName((TGCallProblemKind)kind.integerValue)];
	[info appendFormat:@"problems=%@\n",
		names.count ? [names componentsJoinedByString:@","] : @"none"];
	return info;
}

+ (void)submitForCallId:(int32_t)callId
			   duration:(NSInteger)duration
				  stars:(NSInteger)stars
			   problems:(NSArray *)problems
				comment:(NSString *)comment
			 completion:(void (^)(TDError *error))completion {
	if (stars > 0 && stars <= kDebugInformationMaxStars)
		[TGCallService sendCallDebugInformation:[self debugInformationForCallId:callId
																	   duration:duration
																		  stars:stars
																	   problems:problems]
									  forCallId:callId
									 completion:nil];
	[TGCallService rateCallId:callId
					   rating:stars
					  comment:comment
					 problems:problems
				   completion:completion];
}

@end
