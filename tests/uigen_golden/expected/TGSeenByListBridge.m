#import "TGSeenByListBridge.h"
#import "TGSeenByFields.h"

@implementation TGSeenByListItem

@end

@implementation TGSeenByListBridge

- (TGSeenByContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGSeenByListItem *item = [[TGSeenByListItem alloc] init];
		item.model = model;
		item.subtitle = TGSeenByTime(model[@"date"]);
		item.title = TGSeenByName(model[@"name"]);
		item.userId = TGSeenByUserId(model[@"id"]);
		[items addObject:item];
	}
	TGSeenByContent *content = [[TGSeenByContent alloc] init];
	content.viewers = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGSeenByListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (NSString *)statusText {
	return [self.handler statusText];
}

@end
