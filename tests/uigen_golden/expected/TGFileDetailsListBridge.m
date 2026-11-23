#import "TGFileDetailsListBridge.h"
#import "TGFileDetailsFields.h"

@implementation TGFileDetailsListItem

@end

@implementation TGFileDetailsListBridge

- (TGFileDetailsContent *)content {
	TGFileDetailsContent *content = [[TGFileDetailsContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.actionRowsModels.count];
		for (NSDictionary *model in self.actionRowsModels) {
			TGFileDetailsListItem *item = [[TGFileDetailsListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = TGFileDetailsDetail(model[@"detail"]);
			item.identifier = TGFileDetailsIdentifier(model[@"identifier"]);
			item.isDisclosure = TGFileDetailsIsDisclosure(model[@"disclosure"]);
			item.isLink = TGFileDetailsIsLink(model[@"link"]);
			item.title = TGFileDetailsTitle(model[@"title"]);
			[items addObject:item];
		}
		content.actionRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.infoRowsModels.count];
		for (NSDictionary *model in self.infoRowsModels) {
			TGFileDetailsListItem *item = [[TGFileDetailsListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = TGFileDetailsDetail(model[@"detail"]);
			item.identifier = TGFileDetailsIdentifier(model[@"identifier"]);
			item.isDisclosure = TGFileDetailsIsDisclosure(model[@"disclosure"]);
			item.isLink = TGFileDetailsIsLink(model[@"link"]);
			item.title = TGFileDetailsTitle(model[@"title"]);
			[items addObject:item];
		}
		content.infoRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGFileDetailsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.actionRowsModels = error ? nil : modelsByList[@"actionRows"];
		strongSelf.infoRowsModels = error ? nil : modelsByList[@"infoRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGFileDetailsItem>)item {
	TGFileDetailsListItem *listItem = (TGFileDetailsListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectActionRowsModel:(NSDictionary *)listItem.model];
}

- (BOOL)isBusy {
	return [self.handler isBusy];
}

- (NSString *)fileTitle {
	return [self.handler fileTitle];
}

@end
