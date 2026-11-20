#import "TGStoryMenuListBridge.h"
#import "TGStoryMenuRowModel.h"

@implementation TGStoryMenuListItem

@end

@implementation TGStoryMenuListBridge

- (TGStoryMenuContent *)content {
	TGStoryMenuContent *content = [[TGStoryMenuContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.libraryModels.count];
		for (TGStoryMenuRowModel *model in self.libraryModels) {
			TGStoryMenuListItem *item = [[TGStoryMenuListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.title = model.title;
			[items addObject:item];
		}
		content.library = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.settingsModels.count];
		for (TGStoryMenuRowModel *model in self.settingsModels) {
			TGStoryMenuListItem *item = [[TGStoryMenuListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.title = model.title;
			[items addObject:item];
		}
		content.settings = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGStoryMenuListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.libraryModels = error ? nil : modelsByList[@"library"];
		strongSelf.settingsModels = error ? nil : modelsByList[@"settings"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGStoryMenuItem>)item {
	TGStoryMenuListItem *listItem = (TGStoryMenuListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectLibraryModel:(TGStoryMenuRowModel *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectSettingsModel:(TGStoryMenuRowModel *)listItem.model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

@end
