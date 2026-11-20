#import "TGPremiumOverviewListBridge.h"
#import "TGPremiumRow.h"

@implementation TGPremiumOverviewListItem

@end

@implementation TGPremiumOverviewListBridge

- (TGPremiumOverviewContent *)content {
	TGPremiumOverviewContent *content = [[TGPremiumOverviewContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.accountRowsModels.count];
		NSUInteger position = 0;
		for (TGPremiumRow *model in self.accountRowsModels) {
			TGPremiumOverviewListItem *item = [[TGPremiumOverviewListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = model.detail;
			item.isActionSubtitle = model.isActionSubtitle;
			item.isActionValue = model.isActionValue;
			item.isDisabledSubtitle = model.isDisabledSubtitle;
			item.isDisclosure = model.isDisclosure;
			item.isLoading = model.isLoading;
			item.isPlainValue = model.isPlainValue;
			item.rowId = (long long)position;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.accountRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.boostRowsModels.count];
		NSUInteger position = 0;
		for (TGPremiumRow *model in self.boostRowsModels) {
			TGPremiumOverviewListItem *item = [[TGPremiumOverviewListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = model.detail;
			item.isActionSubtitle = model.isActionSubtitle;
			item.isActionValue = model.isActionValue;
			item.isDisabledSubtitle = model.isDisabledSubtitle;
			item.isDisclosure = model.isDisclosure;
			item.isLoading = model.isLoading;
			item.isPlainValue = model.isPlainValue;
			item.rowId = (long long)position;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.boostRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.featureRowsModels.count];
		NSUInteger position = 0;
		for (TGPremiumRow *model in self.featureRowsModels) {
			TGPremiumOverviewListItem *item = [[TGPremiumOverviewListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.detail = model.detail;
			item.isActionSubtitle = model.isActionSubtitle;
			item.isActionValue = model.isActionValue;
			item.isDisabledSubtitle = model.isDisabledSubtitle;
			item.isDisclosure = model.isDisclosure;
			item.isLoading = model.isLoading;
			item.isPlainValue = model.isPlainValue;
			item.rowId = (long long)position;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.featureRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.giftCodeRowsModels.count];
		NSUInteger position = 0;
		for (TGPremiumRow *model in self.giftCodeRowsModels) {
			TGPremiumOverviewListItem *item = [[TGPremiumOverviewListItem alloc] init];
			item.model = model;
			item.listIndex = 3;
			item.detail = model.detail;
			item.isActionSubtitle = model.isActionSubtitle;
			item.isActionValue = model.isActionValue;
			item.isDisabledSubtitle = model.isDisabledSubtitle;
			item.isDisclosure = model.isDisclosure;
			item.isLoading = model.isLoading;
			item.isPlainValue = model.isPlainValue;
			item.rowId = (long long)position;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.giftCodeRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.limitRowsModels.count];
		NSUInteger position = 0;
		for (TGPremiumRow *model in self.limitRowsModels) {
			TGPremiumOverviewListItem *item = [[TGPremiumOverviewListItem alloc] init];
			item.model = model;
			item.listIndex = 4;
			item.detail = model.detail;
			item.isActionSubtitle = model.isActionSubtitle;
			item.isActionValue = model.isActionValue;
			item.isDisabledSubtitle = model.isDisabledSubtitle;
			item.isDisclosure = model.isDisclosure;
			item.isLoading = model.isLoading;
			item.isPlainValue = model.isPlainValue;
			item.rowId = (long long)position;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.limitRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGPremiumOverviewListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.accountRowsModels = error ? nil : modelsByList[@"accountRows"];
		strongSelf.boostRowsModels = error ? nil : modelsByList[@"boostRows"];
		strongSelf.featureRowsModels = error ? nil : modelsByList[@"featureRows"];
		strongSelf.giftCodeRowsModels = error ? nil : modelsByList[@"giftCodeRows"];
		strongSelf.limitRowsModels = error ? nil : modelsByList[@"limitRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGPremiumOverviewItem>)item {
	TGPremiumOverviewListItem *listItem = (TGPremiumOverviewListItem *)item;
	if (listItem.listIndex == 1)
		[self.handler selectBoostRowsModel:(TGPremiumRow *)listItem.model];
	else if (listItem.listIndex == 2)
		[self.handler selectFeatureRowsModel:(TGPremiumRow *)listItem.model];
	else if (listItem.listIndex == 3)
		[self.handler selectGiftCodeRowsModel:(TGPremiumRow *)listItem.model];
	else if (listItem.listIndex == 4)
		[self.handler selectLimitRowsModel:(TGPremiumRow *)listItem.model];
}

- (NSString *)accountFooter {
	return [self.handler accountFooter];
}

- (NSString *)featuresFooter {
	return [self.handler featuresFooter];
}

- (NSString *)boostsFooter {
	return [self.handler boostsFooter];
}

- (void)reloadTapped {
	[self.handler reloadTapped];
}

@end
