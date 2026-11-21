#import "TGRootListBridge.h"
#import "TGRootFields.h"

@implementation TGRootListItem

@end

@implementation TGRootListBridge

- (TGRootContent *)content {
	TGRootContent *content = [[TGRootContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.accountRowsModels.count];
		for (NSDictionary *model in self.accountRowsModels) {
			TGRootListItem *item = [[TGRootListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.current = TGRootBool(model[@"current"]);
			item.isAccount = TGRootBool(model[@"isAccount"]);
			item.isLink = TGRootBool(model[@"isLink"]);
			item.key = TGRootKey(model[@"key"]);
			item.removable = TGRootBool(model[@"removable"]);
			item.subtitle = TGRootSubtitle(model[@"subtitle"]);
			item.title = TGRootTitle(model[@"title"]);
			item.unread = TGRootInt(model[@"unread"]);
			item.userId = TGRootInt64(model[@"userId"]);
			[items addObject:item];
		}
		content.accountRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.suggestionRowsModels.count];
		for (NSDictionary *model in self.suggestionRowsModels) {
			TGRootListItem *item = [[TGRootListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.current = TGRootBool(model[@"current"]);
			item.isAccount = TGRootBool(model[@"isAccount"]);
			item.isLink = TGRootBool(model[@"isLink"]);
			item.key = TGRootKey(model[@"key"]);
			item.removable = TGRootBool(model[@"removable"]);
			item.subtitle = TGRootSubtitle(model[@"subtitle"]);
			item.title = TGRootTitle(model[@"title"]);
			item.unread = TGRootInt(model[@"unread"]);
			item.userId = TGRootInt64(model[@"userId"]);
			[items addObject:item];
		}
		content.suggestionRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGRootListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.accountRowsModels = error ? nil : modelsByList[@"accountRows"];
		strongSelf.suggestionRowsModels = error ? nil : modelsByList[@"suggestionRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGRootItem>)item {
	TGRootListItem *listItem = (TGRootListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectAccountRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectSuggestionRowsModel:(NSDictionary *)listItem.model];
}

- (void)dismissItem:(id<TGRootItem>)item {
	TGRootListItem *listItem = (TGRootListItem *)item;
	if (listItem.listIndex == 1)
		[self.handler dismissSuggestionRowsModel:(NSDictionary *)listItem.model];
}

- (void)removeItem:(id<TGRootItem>)item {
	TGRootListItem *listItem = (TGRootListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler removeAccountRowsModel:(NSDictionary *)listItem.model];
}

- (BOOL)showsSuggestions {
	return [self.handler showsSuggestions];
}

- (BOOL)showsLogout {
	return [self.handler showsLogout];
}

- (BOOL)showsStories {
	return [self.handler showsStories];
}

- (NSString *)displayName {
	return [self.handler displayName];
}

- (NSString *)connectionStatus {
	return [self.handler connectionStatus];
}

- (id)profileAvatar {
	return [self.handler profileAvatar];
}

- (NSString *)proxyDetail {
	return [self.handler proxyDetail];
}

- (NSString *)premiumSummary {
	return [self.handler premiumSummary];
}

- (NSString *)versionFooter {
	return [self.handler versionFooter];
}

- (void)addAccount {
	[self.handler addAccount];
}

- (void)changeProfilePhoto {
	[self.handler changeProfilePhoto];
}

- (void)confirmLogout {
	[self.handler confirmLogout];
}

- (void)openAppearance {
	[self.handler openAppearance];
}

- (void)openAppLanguage {
	[self.handler openAppLanguage];
}

- (void)openChatFolders {
	[self.handler openChatFolders];
}

- (void)openData {
	[self.handler openData];
}

- (void)openDevices {
	[self.handler openDevices];
}

- (void)openFAQ {
	[self.handler openFAQ];
}

- (void)openMessageTags {
	[self.handler openMessageTags];
}

- (void)openMyAccount {
	[self.handler openMyAccount];
}

- (void)openMyProfile {
	[self.handler openMyProfile];
}

- (void)openMyStories {
	[self.handler openMyStories];
}

- (void)openNotifications {
	[self.handler openNotifications];
}

- (void)openPremium {
	[self.handler openPremium];
}

- (void)openPrivacy {
	[self.handler openPrivacy];
}

- (void)openPrivacyPolicy {
	[self.handler openPrivacyPolicy];
}

- (void)openProxy {
	[self.handler openProxy];
}

- (void)openPublicPostSearch {
	[self.handler openPublicPostSearch];
}

- (void)openRecentCalls {
	[self.handler openRecentCalls];
}

- (void)openSavedMessages {
	[self.handler openSavedMessages];
}

- (void)openStars {
	[self.handler openStars];
}

- (void)openSupport {
	[self.handler openSupport];
}

- (void)openVerifiedAccounts {
	[self.handler openVerifiedAccounts];
}

@end
