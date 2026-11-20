#import "TGAppearanceListBridge.h"
#import "TGAppearanceRowFields.h"

@implementation TGAppearanceListItem

@end

@implementation TGAppearanceListBridge

- (TGAppearanceContent *)content {
	TGAppearanceContent *content = [[TGAppearanceContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.backgroundRowsModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.backgroundRowsModels) {
			TGAppearanceListItem *item = [[TGAppearanceListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = TGAppearanceRowDetail(model);
			item.isDisclosure = TGAppearanceRowIsDisclosure(model);
			item.isSwitch = TGAppearanceRowIsSwitch(model);
			item.rowId = (long long)position;
			item.title = TGAppearanceRowTitle(model);
			item.value = TGAppearanceRowValue(model);
			[items addObject:item];
			position++;
		}
		content.backgroundRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.chatRowsModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.chatRowsModels) {
			TGAppearanceListItem *item = [[TGAppearanceListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = TGAppearanceRowDetail(model);
			item.isDisclosure = TGAppearanceRowIsDisclosure(model);
			item.isSwitch = TGAppearanceRowIsSwitch(model);
			item.rowId = (long long)position;
			item.title = TGAppearanceRowTitle(model);
			item.value = TGAppearanceRowValue(model);
			[items addObject:item];
			position++;
		}
		content.chatRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.messageRowsModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.messageRowsModels) {
			TGAppearanceListItem *item = [[TGAppearanceListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.detail = TGAppearanceRowDetail(model);
			item.isDisclosure = TGAppearanceRowIsDisclosure(model);
			item.isSwitch = TGAppearanceRowIsSwitch(model);
			item.rowId = (long long)position;
			item.title = TGAppearanceRowTitle(model);
			item.value = TGAppearanceRowValue(model);
			[items addObject:item];
			position++;
		}
		content.messageRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGAppearanceListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.backgroundRowsModels = error ? nil : modelsByList[@"backgroundRows"];
		strongSelf.chatRowsModels = error ? nil : modelsByList[@"chatRows"];
		strongSelf.messageRowsModels = error ? nil : modelsByList[@"messageRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGAppearanceItem>)item {
	TGAppearanceListItem *listItem = (TGAppearanceListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectBackgroundRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectChatRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 2)
		[self.handler selectMessageRowsModel:(NSDictionary *)listItem.model];
}

- (void)toggleItem:(id<TGAppearanceItem>)item on:(BOOL)on {
	TGAppearanceListItem *listItem = (TGAppearanceListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler setBackgroundRowsModel:(NSDictionary *)listItem.model on:on];
	else if (listItem.listIndex == 1)
		[self.handler setChatRowsModel:(NSDictionary *)listItem.model on:on];
	else if (listItem.listIndex == 2)
		[self.handler setMessageRowsModel:(NSDictionary *)listItem.model on:on];
}

@end
