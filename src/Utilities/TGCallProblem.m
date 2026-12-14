#import "TGCallProblem.h"
#import "TDLib.h"

TDCallProblem *TGCallProblemForKind(TGCallProblemKind kind) {
	switch (kind) {
		case TGCallProblemKindEcho:
			return [[TDCallProblemEcho alloc] init];
		case TGCallProblemKindNoise:
			return [[TDCallProblemNoise alloc] init];
		case TGCallProblemKindInterruptions:
			return [[TDCallProblemInterruptions alloc] init];
		case TGCallProblemKindDistortedSpeech:
			return [[TDCallProblemDistortedSpeech alloc] init];
		case TGCallProblemKindSilentLocal:
			return [[TDCallProblemSilentLocal alloc] init];
		case TGCallProblemKindSilentRemote:
			return [[TDCallProblemSilentRemote alloc] init];
		case TGCallProblemKindDropped:
			return [[TDCallProblemDropped alloc] init];
		case TGCallProblemKindDistortedVideo:
			return [[TDCallProblemDistortedVideo alloc] init];
		case TGCallProblemKindPixelatedVideo:
			return [[TDCallProblemPixelatedVideo alloc] init];
	}
	return nil;
}

NSString *TGCallProblemName(TGCallProblemKind kind) {
	switch (kind) {
		case TGCallProblemKindEcho:
			return @"echo";
		case TGCallProblemKindNoise:
			return @"noise";
		case TGCallProblemKindInterruptions:
			return @"interruptions";
		case TGCallProblemKindDistortedSpeech:
			return @"distortedSpeech";
		case TGCallProblemKindSilentLocal:
			return @"silentLocal";
		case TGCallProblemKindSilentRemote:
			return @"silentRemote";
		case TGCallProblemKindDropped:
			return @"dropped";
		case TGCallProblemKindDistortedVideo:
			return @"distortedVideo";
		case TGCallProblemKindPixelatedVideo:
			return @"pixelatedVideo";
	}
	return @"";
}
