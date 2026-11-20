#import "TGOldChannelsListBridge.h"
#import "TGOldChannelFields.h"

@implementation TGOldChannelsListItem

@end

@implementation TGOldChannelsListBridge

- (TGOldChannelsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGOldChannelsListItem *item = [[TGOldChannelsListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.chatId = TGOldChannelId(model[@"id"]);
		item.subtitle = TGOldChannelSubtitle(model[@"isChannel"], model[@"memberCount"], model[@"lastActivityDate"]);
		item.title = TGOldChannelTitle(model[@"title"]);
		[items addObject:item];
	}
	TGOldChannelsContent *content = [[TGOldChannelsContent alloc] init];
	content.channels = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGOldChannelsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGOldChannelsItem>)item {
	[self.handler selectModel:((TGOldChannelsListItem *)item).model];
}

@end
