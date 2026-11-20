#import "TGSupergroupUsernamesListBridge.h"
#import "TGSupergroupUsernameFields.h"

@implementation TGSupergroupUsernamesListItem

@end

@implementation TGSupergroupUsernamesListBridge

- (TGSupergroupUsernamesContent *)content {
	TGSupergroupUsernamesContent *content = [[TGSupergroupUsernamesContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.activeModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.activeModels) {
			TGSupergroupUsernamesListItem *item = [[TGSupergroupUsernamesListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = TGSupergroupUsernameDetail(model[@"editable"]);
			item.position = (NSInteger)position;
			item.title = TGSupergroupUsernameHandle(model[@"username"]);
			[items addObject:item];
			position++;
		}
		content.active = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.disabledModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.disabledModels) {
			TGSupergroupUsernamesListItem *item = [[TGSupergroupUsernamesListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = TGSupergroupUsernameDetail(model[@"editable"]);
			item.position = (NSInteger)position;
			item.title = TGSupergroupUsernameHandle(model[@"username"]);
			[items addObject:item];
			position++;
		}
		content.disabled = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGSupergroupUsernamesListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.activeModels = error ? nil : modelsByList[@"active"];
		strongSelf.disabledModels = error ? nil : modelsByList[@"disabled"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGSupergroupUsernamesItem>)item {
	TGSupergroupUsernamesListItem *listItem = (TGSupergroupUsernamesListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectActiveModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectDisabledModel:(NSDictionary *)listItem.model];
}

- (NSString *)activeHeader {
	return [self.handler activeHeader];
}

- (NSString *)disabledHeader {
	return [self.handler disabledHeader];
}

- (BOOL)hasDisabled {
	return [self.handler hasDisabled];
}

@end
