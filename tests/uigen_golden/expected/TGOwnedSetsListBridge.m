#import "TGOwnedSetsListBridge.h"
#import "TGTableStickerSetRowData.h"

@implementation TGOwnedSetsListItem

@end

@implementation TGOwnedSetsListBridge

- (TGOwnedSetsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGTableStickerSetRowData *model in self.models) {
		TGOwnedSetsListItem *item = [[TGOwnedSetsListItem alloc] init];
		item.model = model;
		item.countText = model.countText;
		item.cover = model.cover;
		item.setId = model.setId;
		item.title = model.title;
		[items addObject:item];
	}
	TGOwnedSetsContent *content = [[TGOwnedSetsContent alloc] init];
	content.sets = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGOwnedSetsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGOwnedSetsItem>)item {
	[self.handler selectModel:((TGOwnedSetsListItem *)item).model];
}

- (NSString *)setsFooter {
	return [self.handler setsFooter];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (BOOL)canLoadMore {
	return [self.handler canLoadMore];
}

- (void)createTapped {
	[self.handler createTapped];
}

- (void)loadMoreSets {
	[self.handler loadMoreSets];
}

@end
