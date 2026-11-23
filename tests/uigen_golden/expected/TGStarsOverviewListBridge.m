#import "TGStarsOverviewListBridge.h"
#import "TGStarsRowModel.h"
#import "TGStarsRowData.h"

@implementation TGStarsOverviewListItem

@end

@implementation TGStarsOverviewListBridge

- (TGStarsOverviewContent *)content {
	TGStarsOverviewContent *content = [[TGStarsOverviewContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.balanceRowsModels.count];
		NSUInteger position = 0;
		for (TGStarsRowModel *model in self.balanceRowsModels) {
			TGStarsOverviewListItem *item = [[TGStarsOverviewListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.destructive = model.destructive;
			item.disabled = model.disabled;
			item.disclosure = model.disclosure;
			item.enabled = model.enabled;
			item.height = model.height;
			item.itemIndex = model.index;
			item.position = (long long)position;
			item.slot = model.slot;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.balanceRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.giftRowsModels.count];
		NSUInteger position = 0;
		for (TGStarsRowModel *model in self.giftRowsModels) {
			TGStarsOverviewListItem *item = [[TGStarsOverviewListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.destructive = model.destructive;
			item.disabled = model.disabled;
			item.disclosure = model.disclosure;
			item.enabled = model.enabled;
			item.height = model.height;
			item.itemIndex = model.index;
			item.position = (long long)position;
			item.slot = model.slot;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.giftRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.giftToolRowsModels.count];
		NSUInteger position = 0;
		for (TGStarsRowModel *model in self.giftToolRowsModels) {
			TGStarsOverviewListItem *item = [[TGStarsOverviewListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.destructive = model.destructive;
			item.disabled = model.disabled;
			item.disclosure = model.disclosure;
			item.enabled = model.enabled;
			item.height = model.height;
			item.itemIndex = model.index;
			item.position = (long long)position;
			item.slot = model.slot;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.giftToolRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.moreRowsModels.count];
		NSUInteger position = 0;
		for (TGStarsRowModel *model in self.moreRowsModels) {
			TGStarsOverviewListItem *item = [[TGStarsOverviewListItem alloc] init];
			item.model = model;
			item.listIndex = 3;
			item.destructive = model.destructive;
			item.disabled = model.disabled;
			item.disclosure = model.disclosure;
			item.enabled = model.enabled;
			item.height = model.height;
			item.itemIndex = model.index;
			item.position = (long long)position;
			item.slot = model.slot;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.moreRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.subscriptionRowsModels.count];
		NSUInteger position = 0;
		for (TGStarsRowModel *model in self.subscriptionRowsModels) {
			TGStarsOverviewListItem *item = [[TGStarsOverviewListItem alloc] init];
			item.model = model;
			item.listIndex = 4;
			item.destructive = model.destructive;
			item.disabled = model.disabled;
			item.disclosure = model.disclosure;
			item.enabled = model.enabled;
			item.height = model.height;
			item.itemIndex = model.index;
			item.position = (long long)position;
			item.slot = model.slot;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.subscriptionRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.transactionRowsModels.count];
		NSUInteger position = 0;
		for (TGStarsRowModel *model in self.transactionRowsModels) {
			TGStarsOverviewListItem *item = [[TGStarsOverviewListItem alloc] init];
			item.model = model;
			item.listIndex = 5;
			item.destructive = model.destructive;
			item.disabled = model.disabled;
			item.disclosure = model.disclosure;
			item.enabled = model.enabled;
			item.height = model.height;
			item.itemIndex = model.index;
			item.position = (long long)position;
			item.slot = model.slot;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.transactionRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGStarsOverviewListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.balanceRowsModels = error ? nil : modelsByList[@"balanceRows"];
		strongSelf.giftRowsModels = error ? nil : modelsByList[@"giftRows"];
		strongSelf.giftToolRowsModels = error ? nil : modelsByList[@"giftToolRows"];
		strongSelf.moreRowsModels = error ? nil : modelsByList[@"moreRows"];
		strongSelf.subscriptionRowsModels = error ? nil : modelsByList[@"subscriptionRows"];
		strongSelf.transactionRowsModels = error ? nil : modelsByList[@"transactionRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGStarsOverviewItem>)item {
	TGStarsOverviewListItem *listItem = (TGStarsOverviewListItem *)item;
	if (listItem.listIndex == 1)
		[self.handler selectGiftRowsModel:(TGStarsRowModel *)listItem.model];
	else if (listItem.listIndex == 2)
		[self.handler selectGiftToolRowsModel:(TGStarsRowModel *)listItem.model];
	else if (listItem.listIndex == 3)
		[self.handler selectMoreRowsModel:(TGStarsRowModel *)listItem.model];
	else if (listItem.listIndex == 4)
		[self.handler selectSubscriptionRowsModel:(TGStarsRowModel *)listItem.model];
	else if (listItem.listIndex == 5)
		[self.handler selectTransactionRowsModel:(TGStarsRowModel *)listItem.model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSString *)reloadTitle {
	return [self.handler reloadTitle];
}

- (NSString *)balanceFooter {
	return [self.handler balanceFooter];
}

- (NSString *)transactionsHeader {
	return [self.handler transactionsHeader];
}

- (NSString *)transactionsFooter {
	return [self.handler transactionsFooter];
}

- (NSString *)subscriptionsHeader {
	return [self.handler subscriptionsHeader];
}

- (NSString *)subscriptionsFooter {
	return [self.handler subscriptionsFooter];
}

- (NSString *)giftsHeader {
	return [self.handler giftsHeader];
}

- (NSString *)giftsFooter {
	return [self.handler giftsFooter];
}

- (NSString *)giftToolsHeader {
	return [self.handler giftToolsHeader];
}

- (NSString *)giftToolsFooter {
	return [self.handler giftToolsFooter];
}

- (NSString *)moreHeader {
	return [self.handler moreHeader];
}

- (NSString *)moreFooter {
	return [self.handler moreFooter];
}

- (void)reloadTapped {
	[self.handler reloadTapped];
}

@end
