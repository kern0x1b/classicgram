#import "TGWallpaperGradientListBridge.h"
#import "TGWallpaperGradientFields.h"
#import "TGWallpaperGradientPresetData.h"
#import "TGWallpaperGradientHeaderData.h"

@implementation TGWallpaperGradientListItem

@end

@implementation TGWallpaperGradientListBridge

- (TGWallpaperGradientContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGWallpaperGradientListItem *item = [[TGWallpaperGradientListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.bottomColor = TGWallpaperGradientBottom(model[@"bottomColor"]);
		item.identifier = TGWallpaperGradientIdentifier(model[@"identifier"]);
		item.title = TGWallpaperGradientTitle(model[@"title"]);
		item.topColor = TGWallpaperGradientTop(model[@"topColor"]);
		[items addObject:item];
	}
	TGWallpaperGradientContent *content = [[TGWallpaperGradientContent alloc] init];
	content.presets = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGWallpaperGradientListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGWallpaperGradientItem>)item {
	[self.handler selectModel:((TGWallpaperGradientListItem *)item).model];
}

- (NSInteger)topColor {
	return [self.handler topColor];
}

- (NSInteger)bottomColor {
	return [self.handler bottomColor];
}

- (NSInteger)rotation {
	return [self.handler rotation];
}

@end
