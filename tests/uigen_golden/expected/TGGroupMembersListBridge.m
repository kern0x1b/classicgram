#import "TGGroupMembersListBridge.h"
#import "TGGroupMemberFields.h"

@implementation TGGroupMembersListItem

@end

@implementation TGGroupMembersListBridge

- (TGGroupMembersContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGGroupMembersListItem *item = [[TGGroupMembersListItem alloc] init];
		item.model = model;
		item.avatarId = TGGroupMemberAvatarId(model[@"id"]);
		item.chatOffline = TGGroupMemberChatOffline(model);
		item.chatOnline = TGGroupMemberChatOnline(model);
		item.emptyHelp = TGGroupMemberEmptyText(model[@"emptyHelp"]);
		item.emptyTitle = TGGroupMemberEmptyText(model[@"emptyTitle"]);
		item.isEmpty = TGGroupMemberIsEmpty(model);
		item.isRetry = TGGroupMemberIsRetry(model);
		item.name = TGGroupMemberName(model[@"name"]);
		item.offline = TGGroupMemberOffline(model);
		item.online = TGGroupMemberOnline(model);
		item.role = TGGroupMemberRole(model);
		item.subtitle = TGGroupMemberSubtitle(model);
		[items addObject:item];
	}
	TGGroupMembersContent *content = [[TGGroupMembersContent alloc] init];
	content.members = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGGroupMembersListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGGroupMembersItem>)item {
	[self.handler selectModel:((TGGroupMembersListItem *)item).model];
}

- (void)longPressItem:(id<TGGroupMembersItem>)item {
	[self.handler longPressModel:((TGGroupMembersListItem *)item).model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSArray *)modeTitles {
	return [self.handler modeTitles];
}

- (NSInteger)mode {
	return [self.handler mode];
}

- (NSString *)sectionCaption {
	return [self.handler sectionCaption];
}

- (BOOL)hasManageActions {
	return [self.handler hasManageActions];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (BOOL)loadFailed {
	return [self.handler loadFailed];
}

- (BOOL)hasMoreMembers {
	return [self.handler hasMoreMembers];
}

- (void)loadMoreMembers {
	[self.handler loadMoreMembers];
}

- (void)manageTapped {
	[self.handler manageTapped];
}

- (void)searchChanged:(NSString *)value {
	[self.handler searchChanged:value];
}

- (void)selectMode:(NSInteger)value {
	[self.handler selectMode:value];
}

@end
