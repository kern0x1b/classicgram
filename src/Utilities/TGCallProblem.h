#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDCallProblem;

typedef NS_ENUM(NSInteger, TGCallProblemKind) {
	TGCallProblemKindEcho,
	TGCallProblemKindNoise,
	TGCallProblemKindInterruptions,
	TGCallProblemKindDistortedSpeech,
	TGCallProblemKindSilentLocal,
	TGCallProblemKindSilentRemote,
	TGCallProblemKindDropped,
	TGCallProblemKindDistortedVideo,
	TGCallProblemKindPixelatedVideo,
};

TDCallProblem *TGCallProblemForKind(TGCallProblemKind kind);
NSString *TGCallProblemName(TGCallProblemKind kind);

NS_ASSUME_NONNULL_END
