#import "TGStoryAlbumItem.h"
#import "TDLib.h"

@implementation TGStoryAlbumItem

+ (instancetype)itemWithAlbum:(TDStoryAlbum *)album {
	if (!album.identifier)
		return nil;
	return [self itemWithIdentifier:album.identifier name:album.name ?: @""];
}

+ (instancetype)itemWithIdentifier:(NSInteger)identifier name:(NSString *)name {
	TGStoryAlbumItem *item = [[TGStoryAlbumItem alloc] init];
	item->_identifier = identifier;
	item->_name = name ?: @"";
	return item;
}

@end
