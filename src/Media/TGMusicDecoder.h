#import <Foundation/Foundation.h>

@class AVAudioPlayer;

@interface TGMusicDecoder : NSObject

+ (void)openPlayerAtPath:(NSString *)path
				fileName:(NSString *)fileName
				   voice:(BOOL)voice
			  completion:(void (^)(AVAudioPlayer *player))completion;

@end
