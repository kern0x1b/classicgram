#import "TGSavedMessagesTagFilterListBridge.h"
#import "TGSavedMessagesTagFilterFields.h"

@implementation TGSavedMessagesTagFilterListItem

@end

@implementation TGSavedMessagesTagFilterListBridge

- (TGSavedMessagesTagFilterContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (TDMessage *model in self.models) {
		TGSavedMessagesTagFilterListItem *item = [[TGSavedMessagesTagFilterListItem alloc] init];
		item.model = model;
		item.position = (long long)position;
		item.subtitle = TGSavedTagFilterSubtitle(model);
		item.title = TGSavedTagFilterTitle(model);
		[items addObject:item];
		position++;
	}
	TGSavedMessagesTagFilterContent *content = [[TGSavedMessagesTagFilterContent alloc] init];
	content.messages = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGSavedMessagesTagFilterListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGSavedMessagesTagFilterItem>)item {
	[self.handler selectModel:((TGSavedMessagesTagFilterListItem *)item).model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (BOOL)canLoadMore {
	return [self.handler canLoadMore];
}

- (void)loadMoreMessages {
	[self.handler loadMoreMessages];
}

@end
