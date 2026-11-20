#import "TGGroupAddMembersListBridge.h"
#import "TDUser.h"
#import "TGGroupAddMembersFields.h"

@implementation TGGroupAddMembersListItem

@end

@implementation TGGroupAddMembersListBridge

- (TGGroupAddMembersContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (TDUser *model in self.models) {
		TGGroupAddMembersListItem *item = [[TGGroupAddMembersListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.rowId = (long long)position;
		item.subtitle = TGGroupAddMembersSubtitle(model);
		item.title = TGGroupAddMembersName(model);
		[items addObject:item];
		position++;
	}
	TGGroupAddMembersContent *content = [[TGGroupAddMembersContent alloc] init];
	content.users = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGGroupAddMembersListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGGroupAddMembersItem>)item {
	[self.handler selectModel:((TGGroupAddMembersListItem *)item).model];
}

- (BOOL)canAdd {
	return [self.handler canAdd];
}

- (NSString *)statusText {
	return [self.handler statusText];
}

- (BOOL)isSearching {
	return [self.handler isSearching];
}

- (void)addPicked {
	[self.handler addPicked];
}

- (void)setSearchText:(NSString *)value {
	[self.handler setSearchText:value];
}

@end
