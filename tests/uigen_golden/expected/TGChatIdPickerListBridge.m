#import "TGChatIdPickerListBridge.h"
#import "TGChatIdPickerFields.h"

@implementation TGChatIdPickerListItem

@end

@implementation TGChatIdPickerListBridge

- (TGChatIdPickerContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGChatIdPickerListItem *item = [[TGChatIdPickerListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.chatId = TGChatIdPickerChatId(model[@"id"]);
		item.title = TGChatIdPickerTitle(model[@"title"]);
		[items addObject:item];
	}
	TGChatIdPickerContent *content = [[TGChatIdPickerContent alloc] init];
	content.chats = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGChatIdPickerListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGChatIdPickerItem>)item {
	[self.handler selectModel:((TGChatIdPickerListItem *)item).model];
}

- (NSString *)pickerTitle {
	return [self.handler pickerTitle];
}

- (NSString *)promptText {
	return [self.handler promptText];
}

- (NSString *)confirmButtonTitle {
	return [self.handler confirmButtonTitle];
}

- (BOOL)showsConfirm {
	return [self.handler showsConfirm];
}

- (BOOL)canConfirm {
	return [self.handler canConfirm];
}

- (void)confirm {
	[self.handler confirm];
}

@end
