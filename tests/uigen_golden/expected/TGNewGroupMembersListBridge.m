#import "TGNewGroupMembersListBridge.h"
#import "TDUser.h"
#import "TGNewGroupMemberFields.h"

@implementation TGNewGroupMembersListItem

@end

@implementation TGNewGroupMembersListBridge

- (TGNewGroupMembersContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TDUser *model in self.models) {
		TGNewGroupMembersListItem *item = [[TGNewGroupMembersListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.title = TGNewGroupMemberName(model);
		item.userId = model.identifier;
		[items addObject:item];
	}
	TGNewGroupMembersContent *content = [[TGNewGroupMembersContent alloc] init];
	content.contacts = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGNewGroupMembersListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGNewGroupMembersItem>)item {
	[self.handler selectModel:((TGNewGroupMembersListItem *)item).model];
}

@end
