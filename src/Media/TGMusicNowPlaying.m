#import "TGMusicNowPlaying.h"
#import "TGMusicPlayer.h"
#import "TGFileDownloadService.h"
#import "TGLazyFramework.h"
#import <MediaPlayer/MediaPlayer.h>

@implementation TGMusicNowPlaying {
	NSMutableDictionary *_artwork;
	NSMutableSet *_artworkRequested;
	NSUInteger _generation;
}

+ (instancetype)shared {
	static TGMusicNowPlaying *shared = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{ shared = [[TGMusicNowPlaying alloc] init]; });
	return shared;
}

- (void)updateWithTrack:(NSDictionary *)track
			   duration:(NSTimeInterval)duration
			currentTime:(NSTimeInterval)currentTime
				playing:(BOOL)playing
		 didLoadArtwork:(void (^)(void))didLoadArtwork
{
	if (!track)
		return;
	if ([track[TGMusicTrackIsVoice] boolValue]) {
		[self clear];
		return;
	}
	Class centre = TGMPClass(MPNowPlayingInfoCenter);
	if (!centre)
		return;
	NSMutableDictionary *info = [NSMutableDictionary dictionary];
	info[TGMPString(MPMediaItemPropertyTitle)] = track[TGMusicTrackTitle] ?: @"Audio";
	NSString *performer = track[TGMusicTrackPerformer];
	if (performer.length)
		info[TGMPString(MPMediaItemPropertyArtist)] = performer;
	info[TGMPString(MPMediaItemPropertyPlaybackDuration)] = [NSNumber numberWithDouble:duration];
	info[TGMPString(MPNowPlayingInfoPropertyElapsedPlaybackTime)] = [NSNumber numberWithDouble:currentTime];
	info[TGMPString(MPNowPlayingInfoPropertyPlaybackRate)] = [NSNumber numberWithDouble:(playing ? 1.0 : 0.0)];

	UIImage *cover = [self artworkForTrack:track didLoad:didLoadArtwork];
	Class artworkClass = TGMPClass(MPMediaItemArtwork);
	NSString *artworkKey = TGMPString(MPMediaItemPropertyArtwork);
	if (cover && artworkClass && artworkKey.length) {
		id artwork = [[artworkClass alloc] initWithImage:cover];
		if (artwork)
			info[artworkKey] = artwork;
	}

	[(MPNowPlayingInfoCenter *)[centre defaultCenter] setNowPlayingInfo:info];
}

- (void)clear {
	Class centre = TGMPClass(MPNowPlayingInfoCenter);
	if (centre)
		[(MPNowPlayingInfoCenter *)[centre defaultCenter] setNowPlayingInfo:nil];
}

- (UIImage *)artworkForTrack:(NSDictionary *)track didLoad:(void (^)(void))didLoad {
	long long coverId = [track[TGMusicTrackAlbumCoverId] longLongValue];
	NSString *uniqueId = track[TGMusicTrackAlbumCoverUniqueId];
	if (coverId <= 0 || !uniqueId.length)
		return nil;
	UIImage *cached = _artwork[uniqueId];
	if (cached)
		return cached;

	if ([_artworkRequested containsObject:uniqueId])
		return nil;
	if (!_artworkRequested)
		_artworkRequested = [NSMutableSet set];
	[_artworkRequested addObject:uniqueId];

	NSUInteger generation = _generation;
	[TGFileDownloadService downloadFile:coverId completion:^(NSString *path) {
		if (generation != _generation || !path.length)
			return;
		UIImage *image = [UIImage imageWithContentsOfFile:path];
		if (!image)
			return;
		if (!_artwork)
			_artwork = [NSMutableDictionary dictionary];
		_artwork[uniqueId] = image;
		if (didLoad)
			didLoad();
	}];
	return nil;
}

- (void)resetArtwork {
	_generation++;
	_artwork = nil;
	_artworkRequested = nil;
}

@end
