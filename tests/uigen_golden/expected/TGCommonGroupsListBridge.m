#import "TGCommonGroupsListBridge.h"
#import "TGProfileStyle.h"

@implementation TGCommonGroupsListItem

@end

@implementation TGCommonGroupsListBridge

- (TGCommonGroupsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGCommonGroupsListItem *item = [[TGCommonGroupsListItem alloc] init];
		item.model = model;
		item.chatId = TGProfileInt64(model[@"id"]);
		item.title = TGProfileText(model[@"title"]);
		[items addObject:item];
	}
	TGCommonGroupsContent *content = [[TGCommonGroupsContent alloc] init];
	content.chats = items;
	content.isLoading = !self.loaded;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGCommonGroupsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGCommonGroupsItem>)item {
	[self.handler selectModel:((TGCommonGroupsListItem *)item).model];
}

- (BOOL)loadFailedNotice {
	return [self.handler loadFailedNotice];
}

@end
