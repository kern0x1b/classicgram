#import "TGAppLanguageListBridge.h"
#import "TGLanguagePackRowModel.h"

@implementation TGAppLanguageListItem

@end

@implementation TGAppLanguageListBridge

- (TGAppLanguageContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGLanguagePackRowModel *model in self.models) {
		TGAppLanguageListItem *item = [[TGAppLanguageListItem alloc] init];
		item.model = model;
		item.checked = model.checked;
		item.identifier = model.identifier;
		item.removable = model.removable;
		item.subtitle = model.subtitle;
		item.title = model.title;
		[items addObject:item];
	}
	TGAppLanguageContent *content = [[TGAppLanguageContent alloc] init];
	content.languages = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGAppLanguageListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGAppLanguageItem>)item {
	[self.handler selectModel:((TGAppLanguageListItem *)item).model];
}

- (void)removeItem:(id<TGAppLanguageItem>)item {
	[self.handler removeModel:((TGAppLanguageListItem *)item).model];
}

- (BOOL)showsTranslateButton {
	return [self.handler showsTranslateButton];
}

- (void)setShowsTranslateButton:(BOOL)value {
	[self.handler setShowsTranslateButton:value];
}

@end
