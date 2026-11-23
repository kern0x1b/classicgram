#import "TGSearchListBridge.h"
#import "TGSearchRowModel.h"

@implementation TGSearchListItem

@end

@implementation TGSearchListBridge

- (TGSearchContent *)content {
	TGSearchContent *content = [[TGSearchContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.rowsModels.count];
		for (TGSearchRowModel *model in self.rowsModels) {
			TGSearchListItem *item = [[TGSearchListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.selected = [self.handler isSelectedRowsModel:model];
			item.clearable = model.clearable;
			item.first = model.first;
			item.generic = model.generic;
			item.image = model.image;
			item.isMessage = model.isMessage;
			item.removable = model.removable;
			item.row = model.row;
			item.rowId = model.rowId;
			item.sectionTitle = model.sectionTitle;
			item.title = model.title;
			[items addObject:item];
		}
		content.rows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.tagsModels.count];
		for (TGSearchRowModel *model in self.tagsModels) {
			TGSearchListItem *item = [[TGSearchListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.selected = [self.handler isSelectedTagsModel:model];
			item.clearable = model.clearable;
			item.first = model.first;
			item.generic = model.generic;
			item.image = model.image;
			item.isMessage = model.isMessage;
			item.removable = model.removable;
			item.row = model.row;
			item.rowId = model.rowId;
			item.sectionTitle = model.sectionTitle;
			item.title = model.title;
			[items addObject:item];
		}
		content.tags = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGSearchListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.rowsModels = error ? nil : modelsByList[@"rows"];
		strongSelf.tagsModels = error ? nil : modelsByList[@"tags"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGSearchItem>)item {
	TGSearchListItem *listItem = (TGSearchListItem *)item;
}

- (void)longPressItem:(id<TGSearchItem>)item {
	TGSearchListItem *listItem = (TGSearchListItem *)item;
}

- (void)removeItem:(id<TGSearchItem>)item {
	TGSearchListItem *listItem = (TGSearchListItem *)item;
}

- (NSString *)searchPlaceholder {
	return [self.handler searchPlaceholder];
}

- (NSString *)searchStatusText {
	return [self.handler searchStatusText];
}

- (NSArray *)scopeSegments {
	return [self.handler scopeSegments];
}

- (NSInteger)scopeIndex {
	return [self.handler scopeIndex];
}

- (BOOL)hasMore {
	return [self.handler hasMore];
}

- (BOOL)filterVisible {
	return [self.handler filterVisible];
}

- (NSInteger)filterHeight {
	return [self.handler filterHeight];
}

- (BOOL)chatTypesVisible {
	return [self.handler chatTypesVisible];
}

- (NSArray *)chatTitles {
	return [self.handler chatTitles];
}

- (NSInteger)chatTypeIndex {
	return [self.handler chatTypeIndex];
}

- (NSString *)scopeTitle {
	return [self.handler scopeTitle];
}

- (NSString *)senderTitle {
	return [self.handler senderTitle];
}

- (BOOL)isScoped {
	return [self.handler isScoped];
}

- (BOOL)showSender {
	return [self.handler showSender];
}

- (BOOL)senderSelected {
	return [self.handler senderSelected];
}

- (BOOL)hasTags {
	return [self.handler hasTags];
}

- (NSString *)sheetTitle {
	return [self.handler sheetTitle];
}

- (void)senderOptionsWithCompletion:(void (^)(NSArray *titles))completion {
	[self.handler senderOptionsWithCompletion:completion];
}

- (void)applySender:(NSInteger)value {
	[self.handler applySender:value];
}

- (void)cancel {
	[self.handler cancel];
}

- (void)leaveScope {
	[self.handler leaveScope];
}

- (void)loadMore {
	[self.handler loadMore];
}

- (void)searchTextChanged:(NSString *)value {
	[self.handler searchTextChanged:value];
}

- (void)selectChatType:(NSInteger)value {
	[self.handler selectChatType:value];
}

- (void)selectScope:(NSInteger)value {
	[self.handler selectScope:value];
}

- (void)selectTag:(NSInteger)value {
	[self.handler selectTag:value];
}

- (void)senderTapped {
	[self.handler senderTapped];
}

@end
