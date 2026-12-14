#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGAudioSessionMode) {
	TGAudioSessionModeInactive = 0,
	TGAudioSessionModePlayback = 1,
	TGAudioSessionModeRecording = 2,
	TGAudioSessionModeCall = 3,
};

@interface TGAudioSession : NSObject

+ (instancetype)shared;

- (void)setMode:(TGAudioSessionMode)mode forUser:(id)user;

@end

NS_ASSUME_NONNULL_END
