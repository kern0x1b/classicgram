#import "TGChatListListBridge.h"
#import "TGChatListRowModel.h"

@implementation TGChatListListItem

@end

@implementation TGChatListListBridge

- (TGChatListContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGChatListRowModel *model in self.models) {
		TGChatListListItem *item = [[TGChatListListItem alloc] init];
		item.model = model;
		item.canRemove = model.canRemove;
		item.data = model.data;
		item.identifier = model.identifier;
		item.isChat = model.isChat;
		item.isHeader = model.isHeader;
		item.isPinned = model.isPinned;
		item.isSearch = model.isSearch;
		item.removeTitle = model.removeTitle;
		[items addObject:item];
	}
	TGChatListContent *content = [[TGChatListContent alloc] init];
	content.rows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGChatListListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGChatListItem>)item {
	[self.handler selectModel:((TGChatListListItem *)item).model];
}

- (void)removeItem:(id<TGChatListItem>)item {
	[self.handler removeModel:((TGChatListListItem *)item).model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (BOOL)hasHeaders {
	return [self.handler hasHeaders];
}

- (BOOL)hasPinned {
	return [self.handler hasPinned];
}

- (BOOL)canReorderPinned {
	return [self.handler canReorderPinned];
}

- (BOOL)hasChats {
	return [self.handler hasChats];
}

- (BOOL)hasSearch {
	return [self.handler hasSearch];
}

- (void)movePinned:(NSInteger)from to:(NSInteger)to {
	[self.handler movePinned:from to:to];
}

@end
