#import "TGChatThemeListBridge.h"
#import "TGChatThemeFields.h"

@implementation TGChatThemeListItem

@end

@implementation TGChatThemeListBridge

- (TGChatThemeContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSDictionary *model in self.models) {
		TGChatThemeListItem *item = [[TGChatThemeListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.isNamed = TGChatThemeIsNamed(model[@"name"]);
		item.isNone = TGChatThemeIsNone(model[@"name"]);
		item.rowId = (NSInteger)position;
		item.subtitle = TGChatThemeSubtitle(model[@"name"]);
		item.title = TGChatThemeTitle(model[@"name"]);
		[items addObject:item];
		position++;
	}
	TGChatThemeContent *content = [[TGChatThemeContent alloc] init];
	content.themes = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGChatThemeListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGChatThemeItem>)item {
	[self.handler selectModel:((TGChatThemeListItem *)item).model];
}

@end
