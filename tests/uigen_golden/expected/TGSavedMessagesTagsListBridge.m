#import "TGSavedMessagesTagsListBridge.h"
#import "TGSavedMessagesTagRow.h"
#import "TGSavedMessagesTagFields.h"

@implementation TGSavedMessagesTagsListItem

@end

@implementation TGSavedMessagesTagsListBridge

- (TGSavedMessagesTagsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGSavedMessagesTagRow *model in self.models) {
		TGSavedMessagesTagsListItem *item = [[TGSavedMessagesTagsListItem alloc] init];
		item.model = model;
		item.badge = TGSavedMessagesTagBadge(model);
		item.glyph = TGSavedMessagesTagGlyph(model);
		item.glyphImage = TGSavedMessagesTagGlyphImage(model);
		item.key = model.key;
		item.subtitle = TGSavedMessagesTagSubtitle(model);
		item.title = TGSavedMessagesTagTitle(model);
		[items addObject:item];
	}
	TGSavedMessagesTagsContent *content = [[TGSavedMessagesTagsContent alloc] init];
	content.tags = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGSavedMessagesTagsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGSavedMessagesTagsItem>)item {
	[self.handler selectModel:((TGSavedMessagesTagsListItem *)item).model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (void)reloadTags {
	[self.handler reloadTags];
}

@end
