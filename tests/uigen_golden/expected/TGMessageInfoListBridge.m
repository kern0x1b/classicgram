#import "TGMessageInfoListBridge.h"
#import "TGMessageInfoRowModel.h"

@implementation TGMessageInfoListItem

@end

@implementation TGMessageInfoListBridge

- (TGMessageInfoContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGMessageInfoRowModel *model in self.models) {
		TGMessageInfoListItem *item = [[TGMessageInfoListItem alloc] init];
		item.model = model;
		item.detail = model.detail;
		item.identifier = model.identifier;
		item.isAction = model.isAction;
		item.isDestructive = model.isDestructive;
		item.isDisclosure = model.isDisclosure;
		item.isRating = model.isRating;
		item.isValue = model.isValue;
		item.sectionTitle = model.sectionTitle;
		item.title = model.title;
		[items addObject:item];
	}
	TGMessageInfoContent *content = [[TGMessageInfoContent alloc] init];
	content.rows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGMessageInfoListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGMessageInfoItem>)item {
	[self.handler selectModel:((TGMessageInfoListItem *)item).model];
}

- (void)changeItem:(id<TGMessageInfoItem>)item value:(NSInteger)value {
	[self.handler changeModel:((TGMessageInfoListItem *)item).model value:value];
}

@end
