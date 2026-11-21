#import "TGStarsDetailListBridge.h"
#import "TGStarsDetailRowModel.h"

@implementation TGStarsDetailListItem

@end

@implementation TGStarsDetailListBridge

- (TGStarsDetailContent *)content {
	TGStarsDetailContent *content = [[TGStarsDetailContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.actionsModels.count];
		for (TGStarsDetailRowModel *model in self.actionsModels) {
			TGStarsDetailListItem *item = [[TGStarsDetailListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.accent = model.accent;
			item.destructive = model.destructive;
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.muted = model.muted;
			item.title = model.title;
			[items addObject:item];
		}
		content.actions = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.detailsModels.count];
		for (TGStarsDetailRowModel *model in self.detailsModels) {
			TGStarsDetailListItem *item = [[TGStarsDetailListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.accent = model.accent;
			item.destructive = model.destructive;
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.muted = model.muted;
			item.title = model.title;
			[items addObject:item];
		}
		content.details = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGStarsDetailListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.actionsModels = error ? nil : modelsByList[@"actions"];
		strongSelf.detailsModels = error ? nil : modelsByList[@"details"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGStarsDetailItem>)item {
	TGStarsDetailListItem *listItem = (TGStarsDetailListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectActionsModel:(TGStarsDetailRowModel *)listItem.model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSString *)commentText {
	return [self.handler commentText];
}

- (NSString *)actionsCommentText {
	return [self.handler actionsCommentText];
}

- (BOOL)hasActions {
	return [self.handler hasActions];
}

- (BOOL)actionsEnabled {
	return [self.handler actionsEnabled];
}

@end
