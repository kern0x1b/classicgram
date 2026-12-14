#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, TGMusicRemoteCommand) {
	TGMusicRemoteCommandNone = 0,
	TGMusicRemoteCommandToggle,
	TGMusicRemoteCommandNext,
	TGMusicRemoteCommandPrevious,
	TGMusicRemoteCommandStop
};

@interface TGMusicRemoteControl : NSObject

+ (void)setReceiving:(BOOL)receiving;
+ (TGMusicRemoteCommand)commandForEvent:(UIEvent *)event;

@end
