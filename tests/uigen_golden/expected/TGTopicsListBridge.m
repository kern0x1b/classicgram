#import "TGTopicsListBridge.h"
#import "TGTopicRowModel.h"

@implementation TGTopicsListItem

@end

@implementation TGTopicsListBridge

- (TGTopicsContent *)content {
	TGTopicsContent *content = [[TGTopicsContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.pinnedModels.count];
		for (TGTopicRowModel *model in self.pinnedModels) {
			TGTopicsListItem *item = [[TGTopicsListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.avatar = model.avatar;
			item.canDelete = model.canDelete;
			item.identifier = model.identifier;
			item.topic = model.topic;
			[items addObject:item];
		}
		content.pinned = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.topicsModels.count];
		for (TGTopicRowModel *model in self.topicsModels) {
			TGTopicsListItem *item = [[TGTopicsListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.avatar = model.avatar;
			item.canDelete = model.canDelete;
			item.identifier = model.identifier;
			item.topic = model.topic;
			[items addObject:item];
		}
		content.topics = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGTopicsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.pinnedModels = error ? nil : modelsByList[@"pinned"];
		strongSelf.topicsModels = error ? nil : modelsByList[@"topics"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGTopicsItem>)item {
	TGTopicsListItem *listItem = (TGTopicsListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectPinnedModel:(TGTopicRowModel *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectTopicsModel:(TGTopicRowModel *)listItem.model];
}

- (void)longPressItem:(id<TGTopicsItem>)item {
	TGTopicsListItem *listItem = (TGTopicsListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler longPressPinnedModel:(TGTopicRowModel *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler longPressTopicsModel:(TGTopicRowModel *)listItem.model];
}

- (void)removeItem:(id<TGTopicsItem>)item {
	TGTopicsListItem *listItem = (TGTopicsListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler removePinnedModel:(TGTopicRowModel *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler removeTopicsModel:(TGTopicRowModel *)listItem.model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (BOOL)showsPinnedSection {
	return [self.handler showsPinnedSection];
}

- (BOOL)hasMoreTopics {
	return [self.handler hasMoreTopics];
}

- (BOOL)showsNewTopicButton {
	return [self.handler showsNewTopicButton];
}

- (BOOL)isReordering {
	return [self.handler isReordering];
}

- (void)finishReordering {
	[self.handler finishReordering];
}

- (void)loadMoreTopics {
	[self.handler loadMoreTopics];
}

- (void)moveFrom:(NSInteger)from to:(NSInteger)to {
	[self.handler moveFrom:from to:to];
}

- (void)newTopicPressed {
	[self.handler newTopicPressed];
}

- (void)reloadTopics {
	[self.handler reloadTopics];
}

- (void)searchChanged:(NSString *)value {
	[self.handler searchChanged:value];
}

- (void)searchSubmitted {
	[self.handler searchSubmitted];
}

@end
