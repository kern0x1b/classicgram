#import "TGDirectMessagesListBridge.h"
#import "TGDirectMessagesFields.h"

@implementation TGDirectMessagesListItem

@end

@implementation TGDirectMessagesListBridge

- (TGDirectMessagesContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (TDDirectMessagesChatTopic *model in self.models) {
		TGDirectMessagesListItem *item = [[TGDirectMessagesListItem alloc] init];
		item.model = model;
		item.position = (long long)position;
		item.subtitle = TGDirectMessagesTopicSubtitle(model);
		item.title = TGDirectMessagesTopicTitle(model);
		[items addObject:item];
		position++;
	}
	TGDirectMessagesContent *content = [[TGDirectMessagesContent alloc] init];
	content.topics = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGDirectMessagesListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGDirectMessagesItem>)item {
	[self.handler selectModel:((TGDirectMessagesListItem *)item).model];
}

- (void)accessoryItem:(id<TGDirectMessagesItem>)item atIndexPath:(NSIndexPath *)indexPath {
	[self.handler accessoryModel:((TGDirectMessagesListItem *)item).model atIndexPath:indexPath];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

@end
