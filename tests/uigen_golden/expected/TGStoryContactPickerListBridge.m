#import "TGStoryContactPickerListBridge.h"
#import "TDUser.h"
#import "TGStoryContactFields.h"

@implementation TGStoryContactPickerListItem

@end

@implementation TGStoryContactPickerListBridge

- (TGStoryContactPickerContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TDUser *model in self.models) {
		TGStoryContactPickerListItem *item = [[TGStoryContactPickerListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.contactId = model.identifier;
		item.title = TGStoryContactName(model);
		[items addObject:item];
	}
	TGStoryContactPickerContent *content = [[TGStoryContactPickerContent alloc] init];
	content.contacts = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGStoryContactPickerListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGStoryContactPickerItem>)item {
	[self.handler selectModel:((TGStoryContactPickerListItem *)item).model];
}

- (NSString *)pickerTitle {
	return [self.handler pickerTitle];
}

- (void)cancelPicker {
	[self.handler cancelPicker];
}

- (void)donePicker {
	[self.handler donePicker];
}

@end
