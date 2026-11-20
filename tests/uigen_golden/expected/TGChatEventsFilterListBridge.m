#import "TGChatEventsFilterListBridge.h"
#import "TGChatEventsFilterFields.h"

@implementation TGChatEventsFilterListItem

@end

@implementation TGChatEventsFilterListBridge

- (TGChatEventsFilterContent *)content {
	TGChatEventsFilterContent *content = [[TGChatEventsFilterContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.adminsModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.adminsModels) {
			TGChatEventsFilterListItem *item = [[TGChatEventsFilterListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.selected = [self.handler isSelectedAdminsModel:model];
			item.detail = TGChatEventsFilterRowDetail(model);
			item.isCheck = TGChatEventsFilterRowIsCheck(model);
			item.isDisclosure = TGChatEventsFilterRowIsDisclosure(model);
			item.isSwitch = TGChatEventsFilterRowIsSwitch(model);
			item.rowId = (NSInteger)position;
			item.title = TGChatEventsFilterRowTitle(model);
			item.value = TGChatEventsFilterRowValue(model);
			[items addObject:item];
			position++;
		}
		content.admins = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.allModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.allModels) {
			TGChatEventsFilterListItem *item = [[TGChatEventsFilterListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.selected = [self.handler isSelectedAllModel:model];
			item.detail = TGChatEventsFilterRowDetail(model);
			item.isCheck = TGChatEventsFilterRowIsCheck(model);
			item.isDisclosure = TGChatEventsFilterRowIsDisclosure(model);
			item.isSwitch = TGChatEventsFilterRowIsSwitch(model);
			item.rowId = (NSInteger)position;
			item.title = TGChatEventsFilterRowTitle(model);
			item.value = TGChatEventsFilterRowValue(model);
			[items addObject:item];
			position++;
		}
		content.all = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.categoriesModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.categoriesModels) {
			TGChatEventsFilterListItem *item = [[TGChatEventsFilterListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.selected = [self.handler isSelectedCategoriesModel:model];
			item.detail = TGChatEventsFilterRowDetail(model);
			item.isCheck = TGChatEventsFilterRowIsCheck(model);
			item.isDisclosure = TGChatEventsFilterRowIsDisclosure(model);
			item.isSwitch = TGChatEventsFilterRowIsSwitch(model);
			item.rowId = (NSInteger)position;
			item.title = TGChatEventsFilterRowTitle(model);
			item.value = TGChatEventsFilterRowValue(model);
			[items addObject:item];
			position++;
		}
		content.categories = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGChatEventsFilterListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.adminsModels = error ? nil : modelsByList[@"admins"];
		strongSelf.allModels = error ? nil : modelsByList[@"all"];
		strongSelf.categoriesModels = error ? nil : modelsByList[@"categories"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGChatEventsFilterItem>)item {
	TGChatEventsFilterListItem *listItem = (TGChatEventsFilterListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectAdminsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 2)
		[self.handler selectCategoriesModel:(NSDictionary *)listItem.model];
}

- (void)toggleItem:(id<TGChatEventsFilterItem>)item on:(BOOL)on {
	TGChatEventsFilterListItem *listItem = (TGChatEventsFilterListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler setAdminsModel:(NSDictionary *)listItem.model on:on];
	else if (listItem.listIndex == 1)
		[self.handler setAllModel:(NSDictionary *)listItem.model on:on];
}

- (BOOL)canDone {
	return [self.handler canDone];
}

- (BOOL)hasAdmins {
	return [self.handler hasAdmins];
}

- (void)cancelPressed {
	[self.handler cancelPressed];
}

- (void)donePressed {
	[self.handler donePressed];
}

@end
