#import "TGStoryViewersListBridge.h"
#import "TGStoryViewersFields.h"

@implementation TGStoryViewersListItem

@end

@implementation TGStoryViewersListBridge

- (TGStoryViewersContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSDictionary *model in self.models) {
		TGStoryViewersListItem *item = [[TGStoryViewersListItem alloc] init];
		item.model = model;
		item.subtitle = TGStoryViewersSubtitle(model);
		item.title = TGStoryViewersTitle(model);
		item.viewerId = (long long)position;
		[items addObject:item];
		position++;
	}
	TGStoryViewersContent *content = [[TGStoryViewersContent alloc] init];
	content.viewers = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGStoryViewersListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGStoryViewersItem>)item {
	[self.handler selectModel:((TGStoryViewersListItem *)item).model];
}

- (NSString *)footerText {
	return [self.handler footerText];
}

- (BOOL)canLoadMore {
	return [self.handler canLoadMore];
}

- (BOOL)showsRetry {
	return [self.handler showsRetry];
}

- (void)loadMore {
	[self.handler loadMore];
}

- (void)retryLoad {
	[self.handler retryLoad];
}

- (void)sortPressed {
	[self.handler sortPressed];
}

@end
