#import "TGReactionListListBridge.h"
#import "TGReactionRowData.h"

@implementation TGReactionListListItem

@end

@implementation TGReactionListListBridge

- (TGReactionListContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (TGReactionRowData *model in self.models) {
		TGReactionListListItem *item = [[TGReactionListListItem alloc] init];
		item.model = model;
		item.emoji = model.emoji;
		item.name = model.name;
		item.photo = model.photo;
		item.position = (NSInteger)position;
		item.senderId = model.senderId;
		[items addObject:item];
		position++;
	}
	TGReactionListContent *content = [[TGReactionListContent alloc] init];
	content.reactors = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGReactionListListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGReactionListItem>)item {
	[self.handler selectModel:((TGReactionListListItem *)item).model];
}

- (void)longPressItem:(id<TGReactionListItem>)item {
	[self.handler longPressModel:((TGReactionListListItem *)item).model];
}

- (NSString *)reactorsTitle {
	return [self.handler reactorsTitle];
}

- (NSArray *)filterTitles {
	return [self.handler filterTitles];
}

- (NSInteger)selectedFilterIndex {
	return [self.handler selectedFilterIndex];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (BOOL)hasMoreRows {
	return [self.handler hasMoreRows];
}

- (void)close {
	[self.handler close];
}

- (void)loadMoreRows {
	[self.handler loadMoreRows];
}

- (void)selectFilter:(NSInteger)value {
	[self.handler selectFilter:value];
}

@end
