#import "TGProxyEditListBridge.h"
#import "TGProxyEditFields.h"

@implementation TGProxyEditListItem

@end

@implementation TGProxyEditListBridge

- (TGProxyEditContent *)content {
	TGProxyEditContent *content = [[TGProxyEditContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.fieldsModels.count];
		for (NSDictionary *model in self.fieldsModels) {
			TGProxyEditListItem *item = [[TGProxyEditListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.checked = TGProxyEditChecked(model);
			item.detail = TGProxyEditDetail(model);
			item.focused = TGProxyEditFocused(model);
			item.identifier = TGProxyEditIdentifier(model);
			item.numeric = TGProxyEditNumeric(model);
			item.placeholder = TGProxyEditPlaceholder(model);
			item.secure = TGProxyEditSecure(model);
			item.title = TGProxyEditTitle(model);
			item.value = TGProxyEditValue(model);
			[items addObject:item];
		}
		content.fields = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.typeModels.count];
		for (NSDictionary *model in self.typeModels) {
			TGProxyEditListItem *item = [[TGProxyEditListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.checked = TGProxyEditChecked(model);
			item.detail = TGProxyEditDetail(model);
			item.focused = TGProxyEditFocused(model);
			item.identifier = TGProxyEditIdentifier(model);
			item.numeric = TGProxyEditNumeric(model);
			item.placeholder = TGProxyEditPlaceholder(model);
			item.secure = TGProxyEditSecure(model);
			item.title = TGProxyEditTitle(model);
			item.value = TGProxyEditValue(model);
			[items addObject:item];
		}
		content.type = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGProxyEditListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.fieldsModels = error ? nil : modelsByList[@"fields"];
		strongSelf.typeModels = error ? nil : modelsByList[@"type"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGProxyEditItem>)item {
	TGProxyEditListItem *listItem = (TGProxyEditListItem *)item;
	if (listItem.listIndex == 1)
		[self.handler selectTypeModel:(NSDictionary *)listItem.model];
}

- (void)changeItem:(id<TGProxyEditItem>)item text:(NSString *)text {
	TGProxyEditListItem *listItem = (TGProxyEditListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler changeFieldsModel:(NSDictionary *)listItem.model text:text];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (BOOL)canSave {
	return [self.handler canSave];
}

- (NSString *)fieldsFooter {
	return [self.handler fieldsFooter];
}

- (BOOL)showsPasteRow {
	return [self.handler showsPasteRow];
}

- (void)pasteLink {
	[self.handler pasteLink];
}

- (void)save {
	[self.handler save];
}

@end
