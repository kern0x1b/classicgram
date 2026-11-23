#import "TGHiddenStoriesListBridge.h"
#import "TGHiddenPosterFields.h"

@implementation TGHiddenStoriesListItem

@end

@implementation TGHiddenStoriesListBridge

- (TGHiddenStoriesContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGHiddenStoriesListItem *item = [[TGHiddenStoriesListItem alloc] init];
		item.model = model;
		item.posterId = TGHiddenPosterId(model[@"id"]);
		item.title = TGHiddenPosterName(model[@"name"]);
		[items addObject:item];
	}
	TGHiddenStoriesContent *content = [[TGHiddenStoriesContent alloc] init];
	content.posters = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGHiddenStoriesListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)unhidePosterAt:(NSInteger)value {
	[self.handler unhidePosterAt:value];
}

@end
