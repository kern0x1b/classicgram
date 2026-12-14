#import "TGStoryAlbum.h"
#import "TDLib.h"

@implementation TGStoryAlbum

- (instancetype)initWithStoryAlbum:(TDStoryAlbum *)album {
	self = [super init];
	if (self) {
		_albumId = album.identifier;
		_name = album.name ?: @"";
	}
	return self;
}

+ (NSArray<TGStoryAlbum *> *)albumsOfStoryAlbums:(NSArray<TDStoryAlbum *> *)albums {
	NSMutableArray<TGStoryAlbum *> *out = [NSMutableArray arrayWithCapacity:albums.count];
	for (TDStoryAlbum *album in albums) {
		if (album.identifier != 0)
			[out addObject:[[TGStoryAlbum alloc] initWithStoryAlbum:album]];
	}
	return out;
}

@end
