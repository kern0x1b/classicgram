#import "TGGroupPublicLinkListBridge.h"
#import "TGPublicChatRowModel.h"

@implementation TGGroupPublicLinkListItem

@end

@implementation TGGroupPublicLinkListBridge

- (TGGroupPublicLinkContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGPublicChatRowModel *model in self.models) {
		TGGroupPublicLinkListItem *item = [[TGGroupPublicLinkListItem alloc] init];
		item.model = model;
		item.identifier = model.identifier;
		item.title = model.title;
		[items addObject:item];
	}
	TGGroupPublicLinkContent *content = [[TGGroupPublicLinkContent alloc] init];
	content.chats = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGGroupPublicLinkListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGGroupPublicLinkItem>)item {
	[self.handler selectModel:((TGGroupPublicLinkListItem *)item).model];
}

- (NSString *)linkName {
	return [self.handler linkName];
}

- (NSString *)statusText {
	return [self.handler statusText];
}

- (NSString *)prefixText {
	return [self.handler prefixText];
}

- (NSString *)chatDetail {
	return [self.handler chatDetail];
}

- (BOOL)isAvailable {
	return [self.handler isAvailable];
}

- (BOOL)canSave {
	return [self.handler canSave];
}

- (BOOL)hasExistingUsername {
	return [self.handler hasExistingUsername];
}

- (BOOL)hasPublicChats {
	return [self.handler hasPublicChats];
}

- (void)removePublicLink {
	[self.handler removePublicLink];
}

- (void)runCheck {
	[self.handler runCheck];
}

- (void)save {
	[self.handler save];
}

- (void)setLinkName:(NSString *)value {
	[self.handler setLinkName:value];
}

@end
