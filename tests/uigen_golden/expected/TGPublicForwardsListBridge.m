#import "TGPublicForwardsListBridge.h"
#import "TGPublicForwardFields.h"

@implementation TGPublicForwardsListItem

@end

@implementation TGPublicForwardsListBridge

- (TGPublicForwardsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSDictionary *model in self.models) {
		TGPublicForwardsListItem *item = [[TGPublicForwardsListItem alloc] init];
		item.model = model;
		item.chatId = TGPublicForwardChatId(model[@"chatId"]);
		item.position = (long long)position;
		item.subtitle = TGPublicForwardViews(model[@"views"]);
		item.title = TGPublicForwardTitle(model[@"title"]);
		[items addObject:item];
		position++;
	}
	TGPublicForwardsContent *content = [[TGPublicForwardsContent alloc] init];
	content.forwards = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGPublicForwardsListBridge *strongSelf = weakSelf;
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

- (BOOL)didFail {
	return [self.handler didFail];
}

- (BOOL)canLoadMore {
	return [self.handler canLoadMore];
}

- (void)loadMoreForwards {
	[self.handler loadMoreForwards];
}

- (void)refresh {
	[self.handler refresh];
}

@end
