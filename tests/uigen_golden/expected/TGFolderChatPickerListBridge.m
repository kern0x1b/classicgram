#import "TGFolderChatPickerListBridge.h"
#import "TGFolderChatPickerFields.h"

@implementation TGFolderChatPickerListItem

@end

@implementation TGFolderChatPickerListBridge

- (TGFolderChatPickerContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGFolderChatPickerListItem *item = [[TGFolderChatPickerListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.chatId = TGFolderChatPickerChatId(model[@"id"]);
		item.subtitle = TGFolderChatPickerSubtitle(model[@"subtitle"]);
		item.title = TGFolderChatPickerTitle(model[@"title"]);
		[items addObject:item];
	}
	TGFolderChatPickerContent *content = [[TGFolderChatPickerContent alloc] init];
	content.chats = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGFolderChatPickerListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGFolderChatPickerItem>)item {
	[self.handler selectModel:((TGFolderChatPickerListItem *)item).model];
}

- (NSString *)pickerTitle {
	return [self.handler pickerTitle];
}

- (BOOL)isLoadingChats {
	return [self.handler isLoadingChats];
}

- (BOOL)hasMoreChats {
	return [self.handler hasMoreChats];
}

- (void)finishPicking {
	[self.handler finishPicking];
}

- (void)loadMoreChats {
	[self.handler loadMoreChats];
}

@end
