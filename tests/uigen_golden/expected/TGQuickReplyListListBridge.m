#import "TGQuickReplyListListBridge.h"
#import "TGQuickReplyShortcutFields.h"

@implementation TGQuickReplyListListItem

@end

@implementation TGQuickReplyListListBridge

- (TGQuickReplyListContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (TDQuickReplyShortcut *model in self.models) {
		TGQuickReplyListListItem *item = [[TGQuickReplyListListItem alloc] init];
		item.model = model;
		item.position = (long long)position;
		item.subtitle = TGQuickReplyShortcutDetail(model);
		item.title = TGQuickReplyShortcutTitle(model);
		[items addObject:item];
		position++;
	}
	TGQuickReplyListContent *content = [[TGQuickReplyListContent alloc] init];
	content.shortcuts = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGQuickReplyListListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGQuickReplyListItem>)item {
	[self.handler selectModel:((TGQuickReplyListListItem *)item).model];
}

- (void)accessoryItem:(id<TGQuickReplyListItem>)item atIndexPath:(NSIndexPath *)indexPath {
	[self.handler accessoryModel:((TGQuickReplyListListItem *)item).model atIndexPath:indexPath];
}

- (void)deleteShortcutAt:(NSInteger)value {
	[self.handler deleteShortcutAt:value];
}

- (void)moveFrom:(NSInteger)from to:(NSInteger)to {
	[self.handler moveFrom:from to:to];
}

@end
