#import "TGInAppFeedback.h"
#import <AudioToolbox/AudioToolbox.h>

@implementation TGInAppFeedback

+ (void)previewToneId:(long long)toneId {
	NSString *stem = [NSString stringWithFormat:@"%lld", toneId];
	NSString *path = [[NSBundle mainBundle] pathForResource:stem ofType:@"caf"];
	if (!path.length)
		return;

	static SystemSoundID playing = 0;
	if (playing != 0) {
		AudioServicesDisposeSystemSoundID(playing);
		playing = 0;
	}
	NSURL *url = [NSURL fileURLWithPath:path];
	if (AudioServicesCreateSystemSoundID((__bridge CFURLRef)url, &playing) != kAudioServicesNoError) {
		playing = 0;
		return;
	}
	AudioServicesPlaySystemSound(playing);
}

+ (void)vibrate {
	AudioServicesPlaySystemSound(kSystemSoundID_Vibrate);
}

@end
