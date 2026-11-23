#import "TGCountryPickerListBridge.h"
#import "TGCountryRowModel.h"

@implementation TGCountryPickerListItem

@end

@implementation TGCountryPickerListBridge

- (TGCountryPickerContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGCountryRowModel *model in self.models) {
		TGCountryPickerListItem *item = [[TGCountryPickerListItem alloc] init];
		item.model = model;
		item.code = model.code;
		item.identifier = model.identifier;
		item.reservesIndex = model.reservesIndex;
		item.sectionTitle = model.sectionTitle;
		item.title = model.title;
		[items addObject:item];
	}
	TGCountryPickerContent *content = [[TGCountryPickerContent alloc] init];
	content.countries = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGCountryPickerListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGCountryPickerItem>)item {
	[self.handler selectModel:((TGCountryPickerListItem *)item).model];
}

- (NSArray *)indexTitles {
	return [self.handler indexTitles];
}

- (void)applyQuery:(NSString *)value {
	[self.handler applyQuery:value];
}

- (void)cancelPressed {
	[self.handler cancelPressed];
}

@end
