#import "TGPrivacyRuleListBridge.h"
#import "TGPrivacyRuleRowModel.h"

@implementation TGPrivacyRuleListItem

@end

@implementation TGPrivacyRuleListBridge

- (TGPrivacyRuleContent *)content {
	TGPrivacyRuleContent *content = [[TGPrivacyRuleContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.exceptionsModels.count];
		for (TGPrivacyRuleRowModel *model in self.exceptionsModels) {
			TGPrivacyRuleListItem *item = [[TGPrivacyRuleListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.selected = [self.handler isSelectedExceptionsModel:model];
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.isCheck = model.isCheck;
			item.isDisclosure = model.isDisclosure;
			item.isSwitch = model.isSwitch;
			item.title = model.title;
			item.value = model.value;
			[items addObject:item];
		}
		content.exceptions = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.valuesModels.count];
		for (TGPrivacyRuleRowModel *model in self.valuesModels) {
			TGPrivacyRuleListItem *item = [[TGPrivacyRuleListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.selected = [self.handler isSelectedValuesModel:model];
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.isCheck = model.isCheck;
			item.isDisclosure = model.isDisclosure;
			item.isSwitch = model.isSwitch;
			item.title = model.title;
			item.value = model.value;
			[items addObject:item];
		}
		content.values = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGPrivacyRuleListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.exceptionsModels = error ? nil : modelsByList[@"exceptions"];
		strongSelf.valuesModels = error ? nil : modelsByList[@"values"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGPrivacyRuleItem>)item {
	TGPrivacyRuleListItem *listItem = (TGPrivacyRuleListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectExceptionsModel:(TGPrivacyRuleRowModel *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectValuesModel:(TGPrivacyRuleRowModel *)listItem.model];
}

- (void)toggleItem:(id<TGPrivacyRuleItem>)item on:(BOOL)on {
	TGPrivacyRuleListItem *listItem = (TGPrivacyRuleListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler setExceptionsModel:(TGPrivacyRuleRowModel *)listItem.model on:on];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSString *)valueFooter {
	return [self.handler valueFooter];
}

- (BOOL)showsExceptions {
	return [self.handler showsExceptions];
}

@end
