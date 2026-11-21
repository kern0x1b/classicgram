#import "TGChatEventsListBridge.h"
#import "TGChatEventRowModel.h"

@implementation TGChatEventsListItem

@end

@implementation TGChatEventsListBridge

- (TGChatEventsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGChatEventRowModel *model in self.models) {
		TGChatEventsListItem *item = [[TGChatEventsListItem alloc] init];
		item.model = model;
		item.body = model.body;
		item.colourId = model.colourId;
		item.date = model.date;
		item.height = model.height;
		item.identifier = model.identifier;
		item.initials = model.initials;
		item.isEvent = model.isEvent;
		item.isFirst = model.isFirst;
		item.isPlainEvent = model.isPlainEvent;
		item.isRetry = model.isRetry;
		item.isSpam = model.isSpam;
		item.isStatus = model.isStatus;
		item.sectionTitle = model.sectionTitle;
		item.statusText = model.statusText;
		item.title = model.title;
		[items addObject:item];
	}
	TGChatEventsContent *content = [[TGChatEventsContent alloc] init];
	content.rows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGChatEventsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGChatEventsItem>)item {
	[self.handler selectModel:((TGChatEventsListItem *)item).model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSString *)filterTitle {
	return [self.handler filterTitle];
}

- (BOOL)hasMore {
	return [self.handler hasMore];
}

- (void)filterPressed {
	[self.handler filterPressed];
}

- (void)loadNextPage {
	[self.handler loadNextPage];
}

- (void)searchChanged:(NSString *)value {
	[self.handler searchChanged:value];
}

- (void)searchSubmitted {
	[self.handler searchSubmitted];
}

@end
