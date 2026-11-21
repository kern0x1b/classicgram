#import "TGEmojiStatusPickerListBridge.h"
#import "TGEmojiStatusPickerFields.h"

@implementation TGEmojiStatusPickerListItem

@end

@implementation TGEmojiStatusPickerListBridge

- (TGEmojiStatusPickerContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSDictionary *model in self.models) {
		TGEmojiStatusPickerListItem *item = [[TGEmojiStatusPickerListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.identifier = (long long)position;
		item.image = TGEmojiStatusPickerImage(model[@"image"]);
		item.title = TGEmojiStatusPickerTitle(model[@"title"]);
		[items addObject:item];
		position++;
	}
	TGEmojiStatusPickerContent *content = [[TGEmojiStatusPickerContent alloc] init];
	content.icons = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGEmojiStatusPickerListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGEmojiStatusPickerItem>)item {
	[self.handler selectModel:((TGEmojiStatusPickerListItem *)item).model];
}

- (NSString *)footerText {
	return [self.handler footerText];
}

- (BOOL)noneSelected {
	return [self.handler noneSelected];
}

- (void)confirmClearRecent {
	[self.handler confirmClearRecent];
}

- (void)tapNoStatus {
	[self.handler tapNoStatus];
}

@end
