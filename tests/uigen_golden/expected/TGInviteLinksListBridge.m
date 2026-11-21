#import "TGInviteLinksListBridge.h"
#import "TGInviteLinksFields.h"

@implementation TGInviteLinksListItem

@end

@implementation TGInviteLinksListBridge

- (TGInviteLinksContent *)content {
	TGInviteLinksContent *content = [[TGInviteLinksContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.linksModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.linksModels) {
			TGInviteLinksListItem *item = [[TGInviteLinksListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.image = TGInviteLinksRowImage(model);
			item.isAction = TGInviteLinksRowIsAction(model);
			item.isDestructive = TGInviteLinksRowIsDestructive(model);
			item.isLink = TGInviteLinksRowIsLink(model);
			item.isLinkPlain = TGInviteLinksRowIsLinkPlain(model);
			item.isRequest = TGInviteLinksRowIsRequest(model);
			item.isRequestPlain = TGInviteLinksRowIsRequestPlain(model);
			item.removeTitle = TGInviteLinksRowRemoveTitle(model);
			item.rowId = (NSInteger)position;
			item.subtitle = TGInviteLinksRowSubtitle(model);
			item.title = TGInviteLinksRowTitle(model);
			[items addObject:item];
			position++;
		}
		content.links = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.primaryModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.primaryModels) {
			TGInviteLinksListItem *item = [[TGInviteLinksListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.image = TGInviteLinksRowImage(model);
			item.isAction = TGInviteLinksRowIsAction(model);
			item.isDestructive = TGInviteLinksRowIsDestructive(model);
			item.isLink = TGInviteLinksRowIsLink(model);
			item.isLinkPlain = TGInviteLinksRowIsLinkPlain(model);
			item.isRequest = TGInviteLinksRowIsRequest(model);
			item.isRequestPlain = TGInviteLinksRowIsRequestPlain(model);
			item.removeTitle = TGInviteLinksRowRemoveTitle(model);
			item.rowId = (NSInteger)position;
			item.subtitle = TGInviteLinksRowSubtitle(model);
			item.title = TGInviteLinksRowTitle(model);
			[items addObject:item];
			position++;
		}
		content.primary = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.requestsModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.requestsModels) {
			TGInviteLinksListItem *item = [[TGInviteLinksListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.image = TGInviteLinksRowImage(model);
			item.isAction = TGInviteLinksRowIsAction(model);
			item.isDestructive = TGInviteLinksRowIsDestructive(model);
			item.isLink = TGInviteLinksRowIsLink(model);
			item.isLinkPlain = TGInviteLinksRowIsLinkPlain(model);
			item.isRequest = TGInviteLinksRowIsRequest(model);
			item.isRequestPlain = TGInviteLinksRowIsRequestPlain(model);
			item.removeTitle = TGInviteLinksRowRemoveTitle(model);
			item.rowId = (NSInteger)position;
			item.subtitle = TGInviteLinksRowSubtitle(model);
			item.title = TGInviteLinksRowTitle(model);
			[items addObject:item];
			position++;
		}
		content.requests = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.revokedModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.revokedModels) {
			TGInviteLinksListItem *item = [[TGInviteLinksListItem alloc] init];
			item.model = model;
			item.listIndex = 3;
			item.image = TGInviteLinksRowImage(model);
			item.isAction = TGInviteLinksRowIsAction(model);
			item.isDestructive = TGInviteLinksRowIsDestructive(model);
			item.isLink = TGInviteLinksRowIsLink(model);
			item.isLinkPlain = TGInviteLinksRowIsLinkPlain(model);
			item.isRequest = TGInviteLinksRowIsRequest(model);
			item.isRequestPlain = TGInviteLinksRowIsRequestPlain(model);
			item.removeTitle = TGInviteLinksRowRemoveTitle(model);
			item.rowId = (NSInteger)position;
			item.subtitle = TGInviteLinksRowSubtitle(model);
			item.title = TGInviteLinksRowTitle(model);
			[items addObject:item];
			position++;
		}
		content.revoked = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGInviteLinksListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.linksModels = error ? nil : modelsByList[@"links"];
		strongSelf.primaryModels = error ? nil : modelsByList[@"primary"];
		strongSelf.requestsModels = error ? nil : modelsByList[@"requests"];
		strongSelf.revokedModels = error ? nil : modelsByList[@"revoked"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGInviteLinksItem>)item {
	TGInviteLinksListItem *listItem = (TGInviteLinksListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectLinksModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectPrimaryModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 2)
		[self.handler selectRequestsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 3)
		[self.handler selectRevokedModel:(NSDictionary *)listItem.model];
}

- (void)removeItem:(id<TGInviteLinksItem>)item {
	TGInviteLinksListItem *listItem = (TGInviteLinksListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler removeLinksModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 3)
		[self.handler removeRevokedModel:(NSDictionary *)listItem.model];
}

- (BOOL)canManageFlag {
	return [self.handler canManageFlag];
}

- (NSString *)primaryFooter {
	return [self.handler primaryFooter];
}

- (NSString *)requestsHeader {
	return [self.handler requestsHeader];
}

- (NSString *)requestsFooter {
	return [self.handler requestsFooter];
}

- (NSString *)linksFooter {
	return [self.handler linksFooter];
}

- (BOOL)hasRequests {
	return [self.handler hasRequests];
}

- (BOOL)hasLinks {
	return [self.handler hasLinks];
}

- (BOOL)hasRevokedLinks {
	return [self.handler hasRevokedLinks];
}

- (void)createTapped {
	[self.handler createTapped];
}

@end
