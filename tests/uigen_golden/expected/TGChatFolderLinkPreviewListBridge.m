#import "TGChatFolderLinkPreviewListBridge.h"
#import "TGChatFolderLinkPreviewFields.h"

@implementation TGChatFolderLinkPreviewListItem

@end

@implementation TGChatFolderLinkPreviewListBridge

- (TGChatFolderLinkPreviewContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGChatFolderLinkPreviewListItem *item = [[TGChatFolderLinkPreviewListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.chatId = TGChatFolderLinkPreviewChatId(model[@"id"]);
		item.title = TGChatFolderLinkPreviewTitle(model[@"title"]);
		[items addObject:item];
	}
	TGChatFolderLinkPreviewContent *content = [[TGChatFolderLinkPreviewContent alloc] init];
	content.chats = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGChatFolderLinkPreviewListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGChatFolderLinkPreviewItem>)item {
	[self.handler selectModel:((TGChatFolderLinkPreviewListItem *)item).model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSString *)joinTitle {
	return [self.handler joinTitle];
}

- (BOOL)canJoin {
	return [self.handler canJoin];
}

- (BOOL)needsJoinAction {
	return [self.handler needsJoinAction];
}

- (NSString *)missingTitle {
	return [self.handler missingTitle];
}

- (NSString *)addedText {
	return [self.handler addedText];
}

- (void)joinPressed {
	[self.handler joinPressed];
}

@end
