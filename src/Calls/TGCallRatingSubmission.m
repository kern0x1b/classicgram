#import "TGCallRatingSubmission.h"

#import "TDLib.h"
#import "TGCall.h"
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
	[info appendFormat:@"end_reason=%@\n", [TGCall shared].endReason ?: @"unknown"];
	[info appendFormat:@"rating=%ld\n", (long)stars];
	[info appendFormat:@"problems=%@\n",
		problems.count ? [problems componentsJoinedByString:@","] : @"none"];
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
