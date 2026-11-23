#import "TGInviteFriendsListBridge.h"
#import "TGInviteFriendFields.h"

@implementation TGInviteFriendsListItem

@end

@implementation TGInviteFriendsListBridge

- (TGInviteFriendsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSDictionary *model in self.models) {
		TGInviteFriendsListItem *item = [[TGInviteFriendsListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.hasPhone = TGInviteFriendHasPhone(model);
		item.noPhone = TGInviteFriendNoPhone(model);
		item.rowId = (long long)position;
		item.subtitle = TGInviteFriendDetail(model);
		item.title = TGInviteFriendName(model);
		[items addObject:item];
		position++;
	}
	TGInviteFriendsContent *content = [[TGInviteFriendsContent alloc] init];
	content.entries = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGInviteFriendsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGInviteFriendsItem>)item {
	[self.handler selectModel:((TGInviteFriendsListItem *)item).model];
}

- (BOOL)canInvite {
	return [self.handler canInvite];
}

- (NSString *)inviteButtonTitle {
	return [self.handler inviteButtonTitle];
}

- (void)invite {
	[self.handler invite];
}

@end
