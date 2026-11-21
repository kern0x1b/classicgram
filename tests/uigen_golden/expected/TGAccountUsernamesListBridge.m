#import "TGAccountUsernamesListBridge.h"
#import "TGAccountUsernameFields.h"

@implementation TGAccountUsernamesListItem

@end

@implementation TGAccountUsernamesListBridge

- (TGAccountUsernamesContent *)content {
	TGAccountUsernamesContent *content = [[TGAccountUsernamesContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.activeModels.count];
		for (NSString *model in self.activeModels) {
			TGAccountUsernamesListItem *item = [[TGAccountUsernamesListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.title = TGUsernameHandle(model);
			item.username = TGUsernameName(model);
			[items addObject:item];
		}
		content.active = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.disabledModels.count];
		for (NSString *model in self.disabledModels) {
			TGAccountUsernamesListItem *item = [[TGAccountUsernamesListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.title = TGUsernameHandle(model);
			item.username = TGUsernameName(model);
			[items addObject:item];
		}
		content.disabled = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGAccountUsernamesListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.activeModels = error ? nil : modelsByList[@"active"];
		strongSelf.disabledModels = error ? nil : modelsByList[@"disabled"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGAccountUsernamesItem>)item {
	TGAccountUsernamesListItem *listItem = (TGAccountUsernamesListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectActiveModel:(NSString *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectDisabledModel:(NSString *)listItem.model];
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
