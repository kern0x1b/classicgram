#import "TGStarsListListBridge.h"
#import "TGStarsListFields.h"

@implementation TGStarsListListItem

@end

@implementation TGStarsListListBridge

- (TGStarsListContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSDictionary *model in self.models) {
		TGStarsListListItem *item = [[TGStarsListListItem alloc] init];
		item.model = model;
		item.badge = TGStarsListBadge(model);
		item.destructive = TGStarsListDestructive(model);
		item.isBadge = TGStarsListIsBadge(model);
		item.isDisclosure = TGStarsListIsDisclosure(model);
		item.isSubtitle = TGStarsListIsSubtitle(model);
		item.isValueAction = TGStarsListIsValueAction(model);
		item.isValuePlain = TGStarsListIsValuePlain(model);
		item.position = (long long)position;
		item.subtitle = TGStarsListSubtitle(model);
		item.title = TGStarsListTitle(model);
		item.value = TGStarsListValue(model);
		[items addObject:item];
		position++;
	}
	TGStarsListContent *content = [[TGStarsListContent alloc] init];
	content.rows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGStarsListListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGStarsListItem>)item {
	[self.handler selectModel:((TGStarsListListItem *)item).model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSArray *)tabTitles {
	return [self.handler tabTitles];
}

- (NSInteger)selectedTab {
	return [self.handler selectedTab];
}

- (NSString *)commentText {
	return [self.handler commentText];
}

- (NSString *)emptyText {
	return [self.handler emptyText];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (BOOL)hasMoreRows {
	return [self.handler hasMoreRows];
}

- (void)loadMoreRows {
	[self.handler loadMoreRows];
}

- (void)selectTab:(NSInteger)value {
	[self.handler selectTab:value];
}

@end
