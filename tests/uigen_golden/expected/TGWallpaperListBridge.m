#import "TGWallpaperListBridge.h"
#import "TGWallpaperFields.h"

@implementation TGWallpaperListItem

@end

@implementation TGWallpaperListBridge

- (TGWallpaperContent *)content {
	TGWallpaperContent *content = [[TGWallpaperContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.accountRowsModels.count];
		for (NSDictionary *model in self.accountRowsModels) {
			TGWallpaperListItem *item = [[TGWallpaperListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = TGWallpaperDetail(model);
			item.identifier = TGWallpaperIdentifier(model[@"identifier"]);
			item.image = TGWallpaperImage(model);
			item.isBlur = TGWallpaperIsBlur(model);
			item.isColour = TGWallpaperIsColour(model);
			item.isCustom = TGWallpaperIsCustom(model);
			item.isGradient = TGWallpaperIsGradient(model);
			item.isImage = TGWallpaperIsImage(model);
			item.isRemove = TGWallpaperIsRemove(model);
			item.isStatus = TGWallpaperIsStatus(model);
			item.title = TGWallpaperTitle(model);
			item.value = TGWallpaperValue(model);
			[items addObject:item];
		}
		content.accountRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.builtinRowsModels.count];
		for (NSDictionary *model in self.builtinRowsModels) {
			TGWallpaperListItem *item = [[TGWallpaperListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = TGWallpaperDetail(model);
			item.identifier = TGWallpaperIdentifier(model[@"identifier"]);
			item.image = TGWallpaperImage(model);
			item.isBlur = TGWallpaperIsBlur(model);
			item.isColour = TGWallpaperIsColour(model);
			item.isCustom = TGWallpaperIsCustom(model);
			item.isGradient = TGWallpaperIsGradient(model);
			item.isImage = TGWallpaperIsImage(model);
			item.isRemove = TGWallpaperIsRemove(model);
			item.isStatus = TGWallpaperIsStatus(model);
			item.title = TGWallpaperTitle(model);
			item.value = TGWallpaperValue(model);
			[items addObject:item];
		}
		content.builtinRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.chooserRowsModels.count];
		for (NSDictionary *model in self.chooserRowsModels) {
			TGWallpaperListItem *item = [[TGWallpaperListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.detail = TGWallpaperDetail(model);
			item.identifier = TGWallpaperIdentifier(model[@"identifier"]);
			item.image = TGWallpaperImage(model);
			item.isBlur = TGWallpaperIsBlur(model);
			item.isColour = TGWallpaperIsColour(model);
			item.isCustom = TGWallpaperIsCustom(model);
			item.isGradient = TGWallpaperIsGradient(model);
			item.isImage = TGWallpaperIsImage(model);
			item.isRemove = TGWallpaperIsRemove(model);
			item.isStatus = TGWallpaperIsStatus(model);
			item.title = TGWallpaperTitle(model);
			item.value = TGWallpaperValue(model);
			[items addObject:item];
		}
		content.chooserRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGWallpaperListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.accountRowsModels = error ? nil : modelsByList[@"accountRows"];
		strongSelf.builtinRowsModels = error ? nil : modelsByList[@"builtinRows"];
		strongSelf.chooserRowsModels = error ? nil : modelsByList[@"chooserRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGWallpaperItem>)item {
	TGWallpaperListItem *listItem = (TGWallpaperListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectAccountRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectBuiltinRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 2)
		[self.handler selectChooserRowsModel:(NSDictionary *)listItem.model];
}

- (void)longPressItem:(id<TGWallpaperItem>)item {
	TGWallpaperListItem *listItem = (TGWallpaperListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler longPressAccountRowsModel:(NSDictionary *)listItem.model];
}

- (NSString *)accountFooter {
	return [self.handler accountFooter];
}

- (void)changeWallpaperBlurred:(BOOL)value {
	[self.handler changeWallpaperBlurred:value];
}

- (void)confirmClearBackgroundList {
	[self.handler confirmClearBackgroundList];
}

@end
