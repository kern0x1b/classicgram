#import "TGStoryItem.h"
#import "TDLib.h"

@implementation TGStoryItem

+ (instancetype)itemWithStory:(TDStory *)story {
	if (!story.identifier)
		return nil;

	TGStoryItemKind kind = TGStoryItemKindUnsupported;
	TDStoryContent *content = story.content;
	if ([content isKindOfClass:[TDStoryContentPhoto class]])
		kind = TGStoryItemKindPhoto;
	else if ([content isKindOfClass:[TDStoryContentVideo class]])
		kind = TGStoryItemKindVideo;
	else if ([content isKindOfClass:[TDStoryContentLive class]])
		kind = TGStoryItemKindLive;

	TGStoryItem *item = [[TGStoryItem alloc] init];
	item->_identifier = story.identifier;
	item->_chatId = story.posterChatId;
	item->_date = story.date;
	item->_caption = story.caption.text ?: @"";
	item->_kind = kind;
	item->_canAddToAlbum = story.canBeAddedToAlbum;
	return item;
}

+ (NSArray<TGStoryItem *> *)itemsWithStories:(NSArray<TDStory *> *)stories {
	NSMutableArray<TGStoryItem *> *items = [NSMutableArray array];
	for (TDStory *story in stories) {
		TGStoryItem *item = [TGStoryItem itemWithStory:story];
		if (item)
			[items addObject:item];
	}
	return items;
}

@end
