#import "TGPrivacyContactPickerListBridge.h"
#import "TDUser.h"
#import "TGPrivacyContactFields.h"

@implementation TGPrivacyContactPickerListItem

@end

@implementation TGPrivacyContactPickerListBridge

- (TGPrivacyContactPickerContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TDUser *model in self.models) {
		TGPrivacyContactPickerListItem *item = [[TGPrivacyContactPickerListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.title = TGPrivacyContactName(model);
		item.userId = model.identifier;
		[items addObject:item];
	}
	TGPrivacyContactPickerContent *content = [[TGPrivacyContactPickerContent alloc] init];
	content.contacts = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGPrivacyContactPickerListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGPrivacyContactPickerItem>)item {
	[self.handler selectModel:((TGPrivacyContactPickerListItem *)item).model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

@end
