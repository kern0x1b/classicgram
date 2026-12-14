#import "TGMusicQueue.h"

@implementation TGMusicQueue {
	NSMutableArray *_tracks;
	NSInteger _index;
}

- (instancetype)init {
	if (!(self = [super init]))
		return nil;
	_tracks = [NSMutableArray array];
	_index = NSNotFound;
	return self;
}

- (NSArray *)tracks {
	return _tracks;
}

- (NSInteger)index {
	return _index;
}

- (NSDictionary *)currentTrack {
	if (_index == NSNotFound || _index >= (NSInteger)_tracks.count)
		return nil;
	return _tracks[_index];
}

- (void)setTracks:(NSArray *)tracks index:(NSInteger)index {
	[_tracks setArray:tracks];
	_index = index;
}

- (void)clear {
	[_tracks removeAllObjects];
	_index = NSNotFound;
}

- (void)selectIndex:(NSInteger)index {
	_index = index;
}

- (NSInteger)indexAfterCurrentWrapping:(BOOL)wrapping {
	NSInteger count = (NSInteger)_tracks.count;
	if (_index == NSNotFound || count == 0)
		return NSNotFound;
	if (self.shuffleEnabled && count > 1) {
		NSInteger pick = _index;
		while (pick == _index)
			pick = (NSInteger)arc4random_uniform((u_int32_t)count);
		return pick;
	}
	if (_index + 1 < count)
		return _index + 1;
	return wrapping ? 0 : NSNotFound;
}

- (BOOL)hasNext {
	if (_index == NSNotFound)
		return NO;
	if (self.repeatMode != TGMusicRepeatOff || self.shuffleEnabled)
		return _tracks.count > 1;
	return _index + 1 < (NSInteger)_tracks.count;
}

- (BOOL)hasPrevious {
	return _index != NSNotFound;
}

@end
