#import "TGProfileListBridge.h"
#import "TGProfileFields.h"

@implementation TGProfileListItem

@end

@implementation TGProfileListBridge

- (TGProfileContent *)content {
	TGProfileContent *content = [[TGProfileContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.actionsModels.count];
		for (NSDictionary *model in self.actionsModels) {
			TGProfileListItem *item = [[TGProfileListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.buttonsData = TGProfileObject(model[@"buttonsData"]);
			item.detail = TGProfileText(model[@"detail"]);
			item.detailData = TGProfileObject(model[@"detailData"]);
			item.hasUser = TGProfileBool(model[@"hasUser"]);
			item.height = TGProfileInt(model[@"height"]);
			item.image = TGProfileObject(model[@"image"]);
			item.isDisclosure = TGProfileNotBool(model[@"isSwitch"]);
			item.isSwitch = TGProfileBool(model[@"isSwitch"]);
			item.key = TGProfileText(model[@"key"]);
			item.needsDownload = TGProfileBool(model[@"needsDownload"]);
			item.noUser = TGProfileNotBool(model[@"hasUser"]);
			item.on = TGProfileBool(model[@"on"]);
			item.plainDetail = TGProfileNotBool(model[@"selectable"]);
			item.selectable = TGProfileBool(model[@"selectable"]);
			item.title = TGProfileText(model[@"title"]);
			item.userId = TGProfileInt64(model[@"userId"]);
			[items addObject:item];
		}
		content.actions = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.detailsModels.count];
		for (NSDictionary *model in self.detailsModels) {
			TGProfileListItem *item = [[TGProfileListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.buttonsData = TGProfileObject(model[@"buttonsData"]);
			item.detail = TGProfileText(model[@"detail"]);
			item.detailData = TGProfileObject(model[@"detailData"]);
			item.hasUser = TGProfileBool(model[@"hasUser"]);
			item.height = TGProfileInt(model[@"height"]);
			item.image = TGProfileObject(model[@"image"]);
			item.isDisclosure = TGProfileNotBool(model[@"isSwitch"]);
			item.isSwitch = TGProfileBool(model[@"isSwitch"]);
			item.key = TGProfileText(model[@"key"]);
			item.needsDownload = TGProfileBool(model[@"needsDownload"]);
			item.noUser = TGProfileNotBool(model[@"hasUser"]);
			item.on = TGProfileBool(model[@"on"]);
			item.plainDetail = TGProfileNotBool(model[@"selectable"]);
			item.selectable = TGProfileBool(model[@"selectable"]);
			item.title = TGProfileText(model[@"title"]);
			item.userId = TGProfileInt64(model[@"userId"]);
			[items addObject:item];
		}
		content.details = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.manageModels.count];
		for (NSDictionary *model in self.manageModels) {
			TGProfileListItem *item = [[TGProfileListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.buttonsData = TGProfileObject(model[@"buttonsData"]);
			item.detail = TGProfileText(model[@"detail"]);
			item.detailData = TGProfileObject(model[@"detailData"]);
			item.hasUser = TGProfileBool(model[@"hasUser"]);
			item.height = TGProfileInt(model[@"height"]);
			item.image = TGProfileObject(model[@"image"]);
			item.isDisclosure = TGProfileNotBool(model[@"isSwitch"]);
			item.isSwitch = TGProfileBool(model[@"isSwitch"]);
			item.key = TGProfileText(model[@"key"]);
			item.needsDownload = TGProfileBool(model[@"needsDownload"]);
			item.noUser = TGProfileNotBool(model[@"hasUser"]);
			item.on = TGProfileBool(model[@"on"]);
			item.plainDetail = TGProfileNotBool(model[@"selectable"]);
			item.selectable = TGProfileBool(model[@"selectable"]);
			item.title = TGProfileText(model[@"title"]);
			item.userId = TGProfileInt64(model[@"userId"]);
			[items addObject:item];
		}
		content.manage = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.membersModels.count];
		for (NSDictionary *model in self.membersModels) {
			TGProfileListItem *item = [[TGProfileListItem alloc] init];
			item.model = model;
			item.listIndex = 3;
			item.buttonsData = TGProfileObject(model[@"buttonsData"]);
			item.detail = TGProfileText(model[@"detail"]);
			item.detailData = TGProfileObject(model[@"detailData"]);
			item.hasUser = TGProfileBool(model[@"hasUser"]);
			item.height = TGProfileInt(model[@"height"]);
			item.image = TGProfileObject(model[@"image"]);
			item.isDisclosure = TGProfileNotBool(model[@"isSwitch"]);
			item.isSwitch = TGProfileBool(model[@"isSwitch"]);
			item.key = TGProfileText(model[@"key"]);
			item.needsDownload = TGProfileBool(model[@"needsDownload"]);
			item.noUser = TGProfileNotBool(model[@"hasUser"]);
			item.on = TGProfileBool(model[@"on"]);
			item.plainDetail = TGProfileNotBool(model[@"selectable"]);
			item.selectable = TGProfileBool(model[@"selectable"]);
			item.title = TGProfileText(model[@"title"]);
			item.userId = TGProfileInt64(model[@"userId"]);
			[items addObject:item];
		}
		content.members = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.photosModels.count];
		for (NSDictionary *model in self.photosModels) {
			TGProfileListItem *item = [[TGProfileListItem alloc] init];
			item.model = model;
			item.listIndex = 4;
			item.buttonsData = TGProfileObject(model[@"buttonsData"]);
			item.detail = TGProfileText(model[@"detail"]);
			item.detailData = TGProfileObject(model[@"detailData"]);
			item.hasUser = TGProfileBool(model[@"hasUser"]);
			item.height = TGProfileInt(model[@"height"]);
			item.image = TGProfileObject(model[@"image"]);
			item.isDisclosure = TGProfileNotBool(model[@"isSwitch"]);
			item.isSwitch = TGProfileBool(model[@"isSwitch"]);
			item.key = TGProfileText(model[@"key"]);
			item.needsDownload = TGProfileBool(model[@"needsDownload"]);
			item.noUser = TGProfileNotBool(model[@"hasUser"]);
			item.on = TGProfileBool(model[@"on"]);
			item.plainDetail = TGProfileNotBool(model[@"selectable"]);
			item.selectable = TGProfileBool(model[@"selectable"]);
			item.title = TGProfileText(model[@"title"]);
			item.userId = TGProfileInt64(model[@"userId"]);
			[items addObject:item];
		}
		content.photos = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGProfileListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.actionsModels = error ? nil : modelsByList[@"actions"];
		strongSelf.detailsModels = error ? nil : modelsByList[@"details"];
		strongSelf.manageModels = error ? nil : modelsByList[@"manage"];
		strongSelf.membersModels = error ? nil : modelsByList[@"members"];
		strongSelf.photosModels = error ? nil : modelsByList[@"photos"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGProfileItem>)item {
	TGProfileListItem *listItem = (TGProfileListItem *)item;
	if (listItem.listIndex == 1)
		[self.handler selectDetailsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 2)
		[self.handler selectManageModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 3)
		[self.handler selectMembersModel:(NSDictionary *)listItem.model];
}

- (void)toggleItem:(id<TGProfileItem>)item on:(BOOL)on {
	TGProfileListItem *listItem = (TGProfileListItem *)item;
	if (listItem.listIndex == 2)
		[self.handler setManageModel:(NSDictionary *)listItem.model on:on];
}

- (BOOL)isPlain {
	return [self.handler isPlain];
}

- (NSString *)pageTitle {
	return [self.handler pageTitle];
}

- (NSString *)headerTitle {
	return [self.handler headerTitle];
}

- (NSString *)headerStatus {
	return [self.handler headerStatus];
}

- (long long)headerStatusDate {
	return [self.handler headerStatusDate];
}

- (NSString *)headerBadge {
	return [self.handler headerBadge];
}

- (NSString *)headerBadgeTone {
	return [self.handler headerBadgeTone];
}

- (id)headerBadgeImage {
	return [self.handler headerBadgeImage];
}

- (id)headerBadgeAnimation {
	return [self.handler headerBadgeAnimation];
}

- (BOOL)headerVariantIsGroup {
	return [self.handler headerVariantIsGroup];
}

- (long long)headerUserId {
	return [self.handler headerUserId];
}

- (long long)headerChatId {
	return [self.handler headerChatId];
}

- (BOOL)headerIsChat {
	return [self.handler headerIsChat];
}

- (NSInteger)headerHeight {
	return [self.handler headerHeight];
}

- (BOOL)showsStory {
	return [self.handler showsStory];
}

- (BOOL)showsPersonal {
	return [self.handler showsPersonal];
}

- (BOOL)showsManage {
	return [self.handler showsManage];
}

- (BOOL)showsMembers {
	return [self.handler showsMembers];
}

- (BOOL)showsDelete {
	return [self.handler showsDelete];
}

- (id)storyData {
	return [self.handler storyData];
}

- (NSString *)personalTitle {
	return [self.handler personalTitle];
}

- (BOOL)notificationsVisible {
	return [self.handler notificationsVisible];
}

- (BOOL)notificationsOn {
	return [self.handler notificationsOn];
}

- (NSString *)sharedDetail {
	return [self.handler sharedDetail];
}

- (BOOL)sharedBusy {
	return [self.handler sharedBusy];
}

- (NSInteger)storyHeader {
	return [self.handler storyHeader];
}

- (double)storyFooter {
	return [self.handler storyFooter];
}

- (NSInteger)detailsHeader {
	return [self.handler detailsHeader];
}

- (double)detailsFooter {
	return [self.handler detailsFooter];
}

- (NSInteger)actionsHeader {
	return [self.handler actionsHeader];
}

- (double)actionsFooter {
	return [self.handler actionsFooter];
}

- (NSInteger)personalHeader {
	return [self.handler personalHeader];
}

- (double)personalFooter {
	return [self.handler personalFooter];
}

- (NSInteger)manageHeader {
	return [self.handler manageHeader];
}

- (double)manageFooter {
	return [self.handler manageFooter];
}

- (NSInteger)membersHeader {
	return [self.handler membersHeader];
}

- (double)membersFooter {
	return [self.handler membersFooter];
}

- (NSInteger)mediaHeader {
	return [self.handler mediaHeader];
}

- (double)mediaFooter {
	return [self.handler mediaFooter];
}

- (NSInteger)deleteHeader {
	return [self.handler deleteHeader];
}

- (double)deleteFooter {
	return [self.handler deleteFooter];
}

- (void)avatarPressed {
	[self.handler avatarPressed];
}

- (void)deleteContact {
	[self.handler deleteContact];
}

- (void)notificationsChanged:(BOOL)value {
	[self.handler notificationsChanged:value];
}

- (void)openPersonal {
	[self.handler openPersonal];
}

- (void)photoLongPressed:(NSInteger)index point:(CGPoint)point {
	[self.handler photoLongPressed:index point:point];
}

- (void)photoPaged:(NSInteger)value {
	[self.handler photoPaged:value];
}

- (void)photoRequested:(NSInteger)value {
	[self.handler photoRequested:value];
}

- (void)sharedMediaTapped {
	[self.handler sharedMediaTapped];
}

- (void)statusPressed {
	[self.handler statusPressed];
}

@end
