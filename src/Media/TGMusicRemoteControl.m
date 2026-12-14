#import "TGMusicRemoteControl.h"

@implementation TGMusicRemoteControl

+ (void)setReceiving:(BOOL)receiving {
	if (receiving)
		[[UIApplication sharedApplication] beginReceivingRemoteControlEvents];
	else
		[[UIApplication sharedApplication] endReceivingRemoteControlEvents];
}

+ (TGMusicRemoteCommand)commandForEvent:(UIEvent *)event {
	if (event.type != UIEventTypeRemoteControl)
		return TGMusicRemoteCommandNone;
	switch (event.subtype) {
		case UIEventSubtypeRemoteControlPlay:
		case UIEventSubtypeRemoteControlPause:
		case UIEventSubtypeRemoteControlTogglePlayPause:
			return TGMusicRemoteCommandToggle;
		case UIEventSubtypeRemoteControlNextTrack:
			return TGMusicRemoteCommandNext;
		case UIEventSubtypeRemoteControlPreviousTrack:
			return TGMusicRemoteCommandPrevious;
		case UIEventSubtypeRemoteControlStop:
			return TGMusicRemoteCommandStop;
		default:
			return TGMusicRemoteCommandNone;
	}
}

@end
