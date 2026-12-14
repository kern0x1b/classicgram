#import <Foundation/Foundation.h>
#import <AVFoundation/AVFoundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGAudioSessionMode) {
	TGAudioSessionModeInactive = 0,
	TGAudioSessionModePlayback = 1,
	TGAudioSessionModeRecording = 2,
	TGAudioSessionModeCall = 3,
};

@interface TGAudioSession : NSObject

+ (instancetype)shared;

- (BOOL)setMode:(TGAudioSessionMode)mode forUser:(id)user;

- (void)setSpeakerOverride:(BOOL)speaker;
- (BOOL)isSpeakerRouted;

- (BOOL)inputIsAvailable;
- (BOOL)recordPermissionSupported;
- (AVAudioSessionRecordPermission)recordPermission;
- (void)requestRecordPermission:(void (^)(BOOL granted))completion;

@end

NS_ASSUME_NONNULL_END
