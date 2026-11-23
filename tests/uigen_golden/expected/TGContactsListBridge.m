#import "TGContactsListBridge.h"
#import "TGContactRowData.h"

@implementation TGContactsListItem

@end

@implementation TGContactsListBridge

- (TGContactsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGContactRowData *model in self.models) {
		TGContactsListItem *item = [[TGContactsListItem alloc] init];
		item.model = model;
		item.canDelete = model.removable;
		item.groupIndex = model.groupIndex;
		item.rowData = TGContactRowDataOfRow(model);
		item.sectionTitle = model.sectionTitle;
		item.userId = model.userId;
		[items addObject:item];
	}
	TGContactsContent *content = [[TGContactsContent alloc] init];
	content.contacts = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGContactsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGContactsItem>)item {
	[self.handler selectModel:((TGContactsListItem *)item).model];
}

- (void)longPressItem:(id<TGContactsItem>)item {
	[self.handler longPressModel:((TGContactsListItem *)item).model];
}

- (void)displayItem:(id<TGContactsItem>)item {
	[self.handler displayModel:((TGContactsListItem *)item).model];
}

- (void)endDisplayItem:(id<TGContactsItem>)item {
	[self.handler endDisplayModel:((TGContactsListItem *)item).model];
}

- (void)removeItem:(id<TGContactsItem>)item {
	[self.handler removeModel:((TGContactsListItem *)item).model];
}

- (BOOL)hasBanner {
	return [self.handler hasBanner];
}

- (NSString *)bannerTitle {
	return [self.handler bannerTitle];
}

- (BOOL)showsActions {
	return [self.handler showsActions];
}

- (BOOL)showsLink {
	return [self.handler showsLink];
}

- (BOOL)hasLeadingSections {
	return [self.handler hasLeadingSections];
}

- (NSArray *)indexTitles {
	return [self.handler indexTitles];
}

- (BOOL)showsSort {
	return [self.handler showsSort];
}

- (void)bannerPressed {
	[self.handler bannerPressed];
}

- (void)contactLinkTapped {
	[self.handler contactLinkTapped];
}

- (void)inviteFriendsTapped {
	[self.handler inviteFriendsTapped];
}

- (void)newChannelTapped {
	[self.handler newChannelTapped];
}

- (void)newGroupTapped {
	[self.handler newGroupTapped];
}

- (void)reloadContacts {
	[self.handler reloadContacts];
}

- (void)searchChanged:(NSString *)value {
	[self.handler searchChanged:value];
}

- (void)sortTapped {
	[self.handler sortTapped];
}

@end
