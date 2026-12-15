#import <UIKit/UIKit.h>

@interface TGMusicNowPlaying : NSObject

+ (instancetype)shared;

- (void)updateWithTrack:(NSDictionary *)track
			   duration:(NSTimeInterval)duration
			currentTime:(NSTimeInterval)currentTime
				playing:(BOOL)playing
		 didLoadArtwork:(void (^)(void))didLoadArtwork;
- (void)clear;

- (UIImage *)artworkForTrack:(NSDictionary *)track didLoad:(void (^)(void))didLoad;
- (void)resetArtwork;

@end
