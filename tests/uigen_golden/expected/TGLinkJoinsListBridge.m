#import "TGLinkJoinsListBridge.h"
#import "TDChatInviteLinkMember.h"
#import "TGLinkJoinFields.h"

@implementation TGLinkJoinsListItem

@end

@implementation TGLinkJoinsListBridge

- (TGLinkJoinsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TDChatInviteLinkMember *model in self.models) {
		TGLinkJoinsListItem *item = [[TGLinkJoinsListItem alloc] init];
		item.model = model;
		item.subtitle = TGLinkJoinDate(model.joinedChatDate);
		item.title = TGLinkJoinName(model.userId);
		item.userId = model.userId;
		[items addObject:item];
	}
	TGLinkJoinsContent *content = [[TGLinkJoinsContent alloc] init];
	content.joins = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGLinkJoinsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGLinkJoinsItem>)item {
	[self.handler selectModel:((TGLinkJoinsListItem *)item).model];
}

- (NSString *)headerText {
	return [self.handler headerText];
}

- (BOOL)hasMore {
	return [self.handler hasMore];
}

- (void)loadMore {
	[self.handler loadMore];
}

@end
