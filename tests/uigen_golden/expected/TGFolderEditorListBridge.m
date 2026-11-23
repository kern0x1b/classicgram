#import "TGFolderEditorListBridge.h"
#import "TGFolderEditorFields.h"
#import "TGTableColourSwatchData.h"

@implementation TGFolderEditorListItem

@end

@implementation TGFolderEditorListBridge

- (TGFolderEditorContent *)content {
	TGFolderEditorContent *content = [[TGFolderEditorContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.deleteRowsModels.count];
		for (NSDictionary *model in self.deleteRowsModels) {
			TGFolderEditorListItem *item = [[TGFolderEditorListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.chatId = TGFolderEditorChatId(model);
			item.colourId = TGFolderEditorColourId(model);
			item.colours = TGFolderEditorColours(model);
			item.detail = TGFolderEditorDetail(model);
			item.enabled = TGFolderEditorEnabled(model);
			item.identifier = TGFolderEditorIdentifier(model[@"identifier"]);
			item.isColour = TGFolderEditorIsColour(model);
			item.isIcon = TGFolderEditorIsIcon(model);
			item.isName = TGFolderEditorIsName(model);
			item.isSwitch = TGFolderEditorIsSwitch(model);
			item.removable = TGFolderEditorRemovable(model);
			item.title = TGFolderEditorTitle(model);
			item.value = TGFolderEditorValue(model);
			[items addObject:item];
		}
		content.deleteRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.detailRowsModels.count];
		for (NSDictionary *model in self.detailRowsModels) {
			TGFolderEditorListItem *item = [[TGFolderEditorListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.chatId = TGFolderEditorChatId(model);
			item.colourId = TGFolderEditorColourId(model);
			item.colours = TGFolderEditorColours(model);
			item.detail = TGFolderEditorDetail(model);
			item.enabled = TGFolderEditorEnabled(model);
			item.identifier = TGFolderEditorIdentifier(model[@"identifier"]);
			item.isColour = TGFolderEditorIsColour(model);
			item.isIcon = TGFolderEditorIsIcon(model);
			item.isName = TGFolderEditorIsName(model);
			item.isSwitch = TGFolderEditorIsSwitch(model);
			item.removable = TGFolderEditorRemovable(model);
			item.title = TGFolderEditorTitle(model);
			item.value = TGFolderEditorValue(model);
			[items addObject:item];
		}
		content.detailRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.excludeRowsModels.count];
		for (NSDictionary *model in self.excludeRowsModels) {
			TGFolderEditorListItem *item = [[TGFolderEditorListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.chatId = TGFolderEditorChatId(model);
			item.colourId = TGFolderEditorColourId(model);
			item.colours = TGFolderEditorColours(model);
			item.detail = TGFolderEditorDetail(model);
			item.enabled = TGFolderEditorEnabled(model);
			item.identifier = TGFolderEditorIdentifier(model[@"identifier"]);
			item.isColour = TGFolderEditorIsColour(model);
			item.isIcon = TGFolderEditorIsIcon(model);
			item.isName = TGFolderEditorIsName(model);
			item.isSwitch = TGFolderEditorIsSwitch(model);
			item.removable = TGFolderEditorRemovable(model);
			item.title = TGFolderEditorTitle(model);
			item.value = TGFolderEditorValue(model);
			[items addObject:item];
		}
		content.excludeRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.includeRowsModels.count];
		for (NSDictionary *model in self.includeRowsModels) {
			TGFolderEditorListItem *item = [[TGFolderEditorListItem alloc] init];
			item.model = model;
			item.listIndex = 3;
			item.chatId = TGFolderEditorChatId(model);
			item.colourId = TGFolderEditorColourId(model);
			item.colours = TGFolderEditorColours(model);
			item.detail = TGFolderEditorDetail(model);
			item.enabled = TGFolderEditorEnabled(model);
			item.identifier = TGFolderEditorIdentifier(model[@"identifier"]);
			item.isColour = TGFolderEditorIsColour(model);
			item.isIcon = TGFolderEditorIsIcon(model);
			item.isName = TGFolderEditorIsName(model);
			item.isSwitch = TGFolderEditorIsSwitch(model);
			item.removable = TGFolderEditorRemovable(model);
			item.title = TGFolderEditorTitle(model);
			item.value = TGFolderEditorValue(model);
			[items addObject:item];
		}
		content.includeRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.inviteRowsModels.count];
		for (NSDictionary *model in self.inviteRowsModels) {
			TGFolderEditorListItem *item = [[TGFolderEditorListItem alloc] init];
			item.model = model;
			item.listIndex = 4;
			item.chatId = TGFolderEditorChatId(model);
			item.colourId = TGFolderEditorColourId(model);
			item.colours = TGFolderEditorColours(model);
			item.detail = TGFolderEditorDetail(model);
			item.enabled = TGFolderEditorEnabled(model);
			item.identifier = TGFolderEditorIdentifier(model[@"identifier"]);
			item.isColour = TGFolderEditorIsColour(model);
			item.isIcon = TGFolderEditorIsIcon(model);
			item.isName = TGFolderEditorIsName(model);
			item.isSwitch = TGFolderEditorIsSwitch(model);
			item.removable = TGFolderEditorRemovable(model);
			item.title = TGFolderEditorTitle(model);
			item.value = TGFolderEditorValue(model);
			[items addObject:item];
		}
		content.inviteRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGFolderEditorListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.deleteRowsModels = error ? nil : modelsByList[@"deleteRows"];
		strongSelf.detailRowsModels = error ? nil : modelsByList[@"detailRows"];
		strongSelf.excludeRowsModels = error ? nil : modelsByList[@"excludeRows"];
		strongSelf.includeRowsModels = error ? nil : modelsByList[@"includeRows"];
		strongSelf.inviteRowsModels = error ? nil : modelsByList[@"inviteRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGFolderEditorItem>)item {
	TGFolderEditorListItem *listItem = (TGFolderEditorListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectDeleteRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectDetailRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 2)
		[self.handler selectExcludeRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 3)
		[self.handler selectIncludeRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 4)
		[self.handler selectInviteRowsModel:(NSDictionary *)listItem.model];
}

- (void)toggleItem:(id<TGFolderEditorItem>)item on:(BOOL)on {
	TGFolderEditorListItem *listItem = (TGFolderEditorListItem *)item;
	if (listItem.listIndex == 2)
		[self.handler setExcludeRowsModel:(NSDictionary *)listItem.model on:on];
	else if (listItem.listIndex == 3)
		[self.handler setIncludeRowsModel:(NSDictionary *)listItem.model on:on];
}

- (void)changeItem:(id<TGFolderEditorItem>)item value:(NSInteger)value {
	TGFolderEditorListItem *listItem = (TGFolderEditorListItem *)item;
	if (listItem.listIndex == 1)
		[self.handler changeDetailRowsModel:(NSDictionary *)listItem.model value:value];
}

- (void)removeItem:(id<TGFolderEditorItem>)item {
	TGFolderEditorListItem *listItem = (TGFolderEditorListItem *)item;
	if (listItem.listIndex == 2)
		[self.handler removeExcludeRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 3)
		[self.handler removeIncludeRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 4)
		[self.handler removeInviteRowsModel:(NSDictionary *)listItem.model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (BOOL)canSave {
	return [self.handler canSave];
}

- (BOOL)draftLoaded {
	return [self.handler draftLoaded];
}

- (BOOL)showsFolderSections {
	return [self.handler showsFolderSections];
}

- (void)nameChanged:(NSString *)value {
	[self.handler nameChanged:value];
}

- (void)saveDraft {
	[self.handler saveDraft];
}

@end
