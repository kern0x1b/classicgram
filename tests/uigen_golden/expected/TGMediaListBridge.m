#import "TGMediaListBridge.h"
#import "TGMediaRowModel.h"
#import "TGMediaGridRowData.h"
#import "TGTableHostedViewData.h"

@implementation TGMediaListItem

@end

@implementation TGMediaListBridge

- (TGMediaContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGMediaRowModel *model in self.models) {
		TGMediaListItem *item = [[TGMediaListItem alloc] init];
		item.model = model;
		item.detail = model.detail;
		item.hasDetails = model.hasDetails;
		item.isGrid = model.isGrid;
		item.isList = model.isList;
		item.messageId = model.messageId;
		item.noDetails = model.noDetails;
		item.rowData = model.rowData;
		item.sectionTitle = model.sectionTitle;
		item.title = model.title;
		[items addObject:item];
	}
	TGMediaContent *content = [[TGMediaContent alloc] init];
	content.rows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGMediaListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGMediaItem>)item {
	[self.handler selectModel:((TGMediaListItem *)item).model];
}

- (void)longPressItem:(id<TGMediaItem>)item {
	[self.handler longPressModel:((TGMediaListItem *)item).model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSArray *)scopeTitles {
	return [self.handler scopeTitles];
}

- (NSInteger)scope {
	return [self.handler scope];
}

- (BOOL)searchVisible {
	return [self.handler searchVisible];
}

- (NSString *)emptyTitle {
	return [self.handler emptyTitle];
}

- (id)emptyImage {
	return [self.handler emptyImage];
}

- (BOOL)hasMore {
	return [self.handler hasMore];
}

- (BOOL)bannerVisible {
	return [self.handler bannerVisible];
}

- (id)bannerView {
	return [self.handler bannerView];
}

- (void)loadMore {
	[self.handler loadMore];
}

- (void)queryChanged:(NSString *)value {
	[self.handler queryChanged:value];
}

- (void)runQuery {
	[self.handler runQuery];
}

- (void)selectScope:(NSInteger)value {
	[self.handler selectScope:value];
}

@end
