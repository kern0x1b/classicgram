#import "TGStoryListListBridge.h"
#import "TGStoryListRowModel.h"

@implementation TGStoryListListItem

@end

@implementation TGStoryListListBridge

- (TGStoryListContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGStoryListRowModel *model in self.models) {
		TGStoryListListItem *item = [[TGStoryListListItem alloc] init];
		item.model = model;
		item.detail = model.detail;
		item.disclosureOnly = model.disclosureOnly;
		item.disclosureWithLongPress = model.disclosureWithLongPress;
		item.identifier = model.identifier;
		item.plainOnly = model.plainOnly;
		item.plainWithLongPress = model.plainWithLongPress;
		item.title = model.title;
		[items addObject:item];
	}
	TGStoryListContent *content = [[TGStoryListContent alloc] init];
	content.stories = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGStoryListListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGStoryListItem>)item {
	[self.handler selectModel:((TGStoryListListItem *)item).model];
}

- (void)longPressItem:(id<TGStoryListItem>)item {
	[self.handler longPressModel:((TGStoryListListItem *)item).model];
}

- (NSString *)pageTitle {
	return [self.handler pageTitle];
}

- (BOOL)isAlbumsList {
	return [self.handler isAlbumsList];
}

- (BOOL)canLoadMore {
	return [self.handler canLoadMore];
}

- (void)createAlbumPressed {
	[self.handler createAlbumPressed];
}

- (void)loadMore {
	[self.handler loadMore];
}

@end
