#import "TGForwardPickerListBridge.h"
#import "TGForwardPickerRow.h"

@implementation TGForwardPickerListItem

@end

@implementation TGForwardPickerListBridge

- (TGForwardPickerContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGForwardPickerRow *model in self.models) {
		TGForwardPickerListItem *item = [[TGForwardPickerListItem alloc] init];
		item.model = model;
		item.height = model.height;
		item.identifier = model.identifier;
		item.isChat = model.isChat;
		item.isEmpty = model.isEmpty;
		item.rowData = model.rowData;
		item.sectionFirst = model.sectionFirst;
		item.sectionKey = model.sectionKey;
		item.sectionTitle = model.sectionTitle;
		[items addObject:item];
	}
	TGForwardPickerContent *content = [[TGForwardPickerContent alloc] init];
	content.rows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGForwardPickerListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGForwardPickerItem>)item {
	[self.handler selectModel:((TGForwardPickerListItem *)item).model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSString *)doneTitle {
	return [self.handler doneTitle];
}

- (BOOL)canFinish {
	return [self.handler canFinish];
}

- (BOOL)allowsMultiplePicks {
	return [self.handler allowsMultiplePicks];
}

- (NSArray *)modeTitles {
	return [self.handler modeTitles];
}

- (NSInteger)modeIndex {
	return [self.handler modeIndex];
}

- (NSArray *)sectionIndexTitles {
	return [self.handler sectionIndexTitles];
}

- (void)cancelPressed {
	[self.handler cancelPressed];
}

- (void)donePressed {
	[self.handler donePressed];
}

- (void)searchChanged:(NSString *)value {
	[self.handler searchChanged:value];
}

- (void)selectMode:(NSInteger)value {
	[self.handler selectMode:value];
}

@end
