#import "TGSavedMessagesListBridge.h"
#import "TGSavedRow.h"

@implementation TGSavedMessagesListItem

@end

@implementation TGSavedMessagesListBridge

- (TGSavedMessagesContent *)content {
	TGSavedMessagesContent *content = [[TGSavedMessagesContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.messageHitsModels.count];
		for (TGSavedRow *model in self.messageHitsModels) {
			TGSavedMessagesListItem *item = [[TGSavedMessagesListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.height = model.height;
			item.identifier = model.identifier;
			item.rowData = model.rowData;
			item.subtitle = model.subtitle;
			item.title = model.title;
			[items addObject:item];
		}
		content.messageHits = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.statusRowsModels.count];
		for (TGSavedRow *model in self.statusRowsModels) {
			TGSavedMessagesListItem *item = [[TGSavedMessagesListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.height = model.height;
			item.identifier = model.identifier;
			item.rowData = model.rowData;
			item.subtitle = model.subtitle;
			item.title = model.title;
			[items addObject:item];
		}
		content.statusRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.topicHitsModels.count];
		for (TGSavedRow *model in self.topicHitsModels) {
			TGSavedMessagesListItem *item = [[TGSavedMessagesListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.height = model.height;
			item.identifier = model.identifier;
			item.rowData = model.rowData;
			item.subtitle = model.subtitle;
			item.title = model.title;
			[items addObject:item];
		}
		content.topicHits = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.topicsModels.count];
		for (TGSavedRow *model in self.topicsModels) {
			TGSavedMessagesListItem *item = [[TGSavedMessagesListItem alloc] init];
			item.model = model;
			item.listIndex = 3;
			item.height = model.height;
			item.identifier = model.identifier;
			item.rowData = model.rowData;
			item.subtitle = model.subtitle;
			item.title = model.title;
			[items addObject:item];
		}
		content.topics = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGSavedMessagesListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.messageHitsModels = error ? nil : modelsByList[@"messageHits"];
		strongSelf.statusRowsModels = error ? nil : modelsByList[@"statusRows"];
		strongSelf.topicHitsModels = error ? nil : modelsByList[@"topicHits"];
		strongSelf.topicsModels = error ? nil : modelsByList[@"topics"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGSavedMessagesItem>)item {
	TGSavedMessagesListItem *listItem = (TGSavedMessagesListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectMessageHitsModel:(TGSavedRow *)listItem.model];
	else if (listItem.listIndex == 2)
		[self.handler selectTopicHitsModel:(TGSavedRow *)listItem.model];
	else if (listItem.listIndex == 3)
		[self.handler selectTopicsModel:(TGSavedRow *)listItem.model];
}

- (void)longPressItem:(id<TGSavedMessagesItem>)item {
	TGSavedMessagesListItem *listItem = (TGSavedMessagesListItem *)item;
	if (listItem.listIndex == 2)
		[self.handler longPressTopicHitsModel:(TGSavedRow *)listItem.model];
	else if (listItem.listIndex == 3)
		[self.handler longPressTopicsModel:(TGSavedRow *)listItem.model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSString *)barTitle {
	return [self.handler barTitle];
}

- (NSArray *)scopeTitles {
	return [self.handler scopeTitles];
}

- (NSInteger)scopeIndex {
	return [self.handler scopeIndex];
}

- (BOOL)showsReminders {
	return [self.handler showsReminders];
}

- (NSInteger)reminderCount {
	return [self.handler reminderCount];
}

- (BOOL)showsTopics {
	return [self.handler showsTopics];
}

- (BOOL)showsTopicHits {
	return [self.handler showsTopicHits];
}

- (BOOL)showsMessageHits {
	return [self.handler showsMessageHits];
}

- (BOOL)showsMessageTail {
	return [self.handler showsMessageTail];
}

- (BOOL)canLoadMoreTopics {
	return [self.handler canLoadMoreTopics];
}

- (BOOL)canLoadMoreMessages {
	return [self.handler canLoadMoreMessages];
}

- (BOOL)showsStatus {
	return [self.handler showsStatus];
}

- (void)barPressed {
	[self.handler barPressed];
}

- (void)loadMoreMessages {
	[self.handler loadMoreMessages];
}

- (void)moveTopicFrom:(NSInteger)from to:(NSInteger)to {
	[self.handler moveTopicFrom:from to:to];
}

- (void)reloadTopics {
	[self.handler reloadTopics];
}

- (void)scopeSelected:(NSInteger)value {
	[self.handler scopeSelected:value];
}

- (void)searchChanged:(NSString *)value {
	[self.handler searchChanged:value];
}

- (void)showReminders {
	[self.handler showReminders];
}

@end
