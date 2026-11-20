#import "TGChatEventsOtherListBridge.h"
#import "TGChatEventsCategoryFields.h"

@implementation TGChatEventsOtherListItem

@end

@implementation TGChatEventsOtherListBridge

- (TGChatEventsOtherContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGChatEventsOtherListItem *item = [[TGChatEventsOtherListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.subtitle = TGChatEventsCategorySubtitle(model[@"subtitle"]);
		item.title = TGChatEventsCategoryTitle(model[@"title"]);
		[items addObject:item];
	}
	TGChatEventsOtherContent *content = [[TGChatEventsOtherContent alloc] init];
	content.categories = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGChatEventsOtherListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGChatEventsOtherItem>)item {
	[self.handler selectModel:((TGChatEventsOtherListItem *)item).model];
}

@end
