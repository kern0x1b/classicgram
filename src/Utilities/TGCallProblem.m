#import "TGCallProblem.h"
#import "TDCallProblemDistortedSpeech.h"
#import "TDCallProblemDistortedVideo.h"
#import "TDCallProblemDropped.h"
#import "TDCallProblemEcho.h"
#import "TDCallProblemInterruptions.h"
#import "TDCallProblemNoise.h"
#import "TDCallProblemPixelatedVideo.h"
#import "TDCallProblemSilentLocal.h"
#import "TDCallProblemSilentRemote.h"

TDCallProblem *TGCallProblemForName(NSString *name) {
	if ([name isEqualToString:@"echo"])
		return [[TDCallProblemEcho alloc] init];
	if ([name isEqualToString:@"noise"])
		return [[TDCallProblemNoise alloc] init];
	if ([name isEqualToString:@"interruptions"])
		return [[TDCallProblemInterruptions alloc] init];
	if ([name isEqualToString:@"distortedSpeech"])
		return [[TDCallProblemDistortedSpeech alloc] init];
	if ([name isEqualToString:@"silentLocal"])
		return [[TDCallProblemSilentLocal alloc] init];
	if ([name isEqualToString:@"silentRemote"])
		return [[TDCallProblemSilentRemote alloc] init];
	if ([name isEqualToString:@"dropped"])
		return [[TDCallProblemDropped alloc] init];
	if ([name isEqualToString:@"distortedVideo"])
		return [[TDCallProblemDistortedVideo alloc] init];
	if ([name isEqualToString:@"pixelatedVideo"])
		return [[TDCallProblemPixelatedVideo alloc] init];
	return nil;
}
