#import "TGBlockedUsersListBridge.h"
#import "TGBlockedSender.h"
#import "TGBlockedUsersFields.h"

@implementation TGBlockedUsersListItem

@end

@implementation TGBlockedUsersListBridge

- (TGBlockedUsersContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGBlockedSender *model in self.models) {
		TGBlockedUsersListItem *item = [[TGBlockedUsersListItem alloc] init];
		item.model = model;
		item.detail = TGBlockedUsersDetail(model);
		item.senderId = model.senderId;
		item.title = TGBlockedUsersTitle(model);
		[items addObject:item];
	}
	TGBlockedUsersContent *content = [[TGBlockedUsersContent alloc] init];
	content.senders = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGBlockedUsersListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (BOOL)loadFailedNotice {
	return [self.handler loadFailedNotice];
}

- (BOOL)canLoadMore {
	return [self.handler canLoadMore];
}

- (void)addSender {
	[self.handler addSender];
}

- (void)loadMoreSenders {
	[self.handler loadMoreSenders];
}

- (void)unblockSenderAt:(NSInteger)value {
	[self.handler unblockSenderAt:value];
}

@end
