#import "TGStickerSetEditorListBridge.h"
#import "TGStickerSetEditorRowModel.h"

@implementation TGStickerSetEditorListItem

@end

@implementation TGStickerSetEditorListBridge

- (TGStickerSetEditorContent *)content {
	TGStickerSetEditorContent *content = [[TGStickerSetEditorContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.fieldsModels.count];
		for (TGStickerSetEditorRowModel *model in self.fieldsModels) {
			TGStickerSetEditorListItem *item = [[TGStickerSetEditorListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = model.detail;
			item.emoji = model.emoji;
			item.identifier = model.identifier;
			item.isAdd = model.isAdd;
			item.isSticker = model.isSticker;
			item.path = model.path;
			item.pending = model.pending;
			item.thumbFileId = model.thumbFileId;
			item.title = model.title;
			item.uniqueId = model.uniqueId;
			[items addObject:item];
		}
		content.fields = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.stickersModels.count];
		for (TGStickerSetEditorRowModel *model in self.stickersModels) {
			TGStickerSetEditorListItem *item = [[TGStickerSetEditorListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = model.detail;
			item.emoji = model.emoji;
			item.identifier = model.identifier;
			item.isAdd = model.isAdd;
			item.isSticker = model.isSticker;
			item.path = model.path;
			item.pending = model.pending;
			item.thumbFileId = model.thumbFileId;
			item.title = model.title;
			item.uniqueId = model.uniqueId;
			[items addObject:item];
		}
		content.stickers = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGStickerSetEditorListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.fieldsModels = error ? nil : modelsByList[@"fields"];
		strongSelf.stickersModels = error ? nil : modelsByList[@"stickers"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGStickerSetEditorItem>)item {
	TGStickerSetEditorListItem *listItem = (TGStickerSetEditorListItem *)item;
	if (listItem.listIndex == 1)
		[self.handler selectStickersModel:(TGStickerSetEditorRowModel *)listItem.model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (BOOL)showsCreate {
	return [self.handler showsCreate];
}

- (BOOL)showsActions {
	return [self.handler showsActions];
}

- (BOOL)canCreate {
	return [self.handler canCreate];
}

- (BOOL)isCreated {
	return [self.handler isCreated];
}

- (NSString *)stickersFooterText {
	return [self.handler stickersFooterText];
}

- (void)actionsTapped {
	[self.handler actionsTapped];
}

- (void)createTapped {
	[self.handler createTapped];
}

- (void)move:(NSInteger)from to:(NSInteger)to {
	[self.handler move:from to:to];
}

@end
