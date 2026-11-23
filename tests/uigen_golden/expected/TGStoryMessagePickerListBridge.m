#import "TGStoryMessagePickerListBridge.h"
#import "TGMessagePresentation.h"
#import "TGStoryMessageFields.h"

@implementation TGStoryMessagePickerListItem

@end

@implementation TGStoryMessagePickerListBridge

- (TGStoryMessagePickerContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (TGMessagePresentation *model in self.models) {
		TGStoryMessagePickerListItem *item = [[TGStoryMessagePickerListItem alloc] init];
		item.model = model;
		item.rowId = (long long)position;
		item.subtitle = TGStoryMessageStamp(model);
		item.title = TGStoryMessagePreview(model);
		[items addObject:item];
		position++;
	}
	TGStoryMessagePickerContent *content = [[TGStoryMessagePickerContent alloc] init];
	content.messages = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGStoryMessagePickerListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGStoryMessagePickerItem>)item {
	[self.handler selectModel:((TGStoryMessagePickerListItem *)item).model];
}

- (NSString *)chatTitle {
	return [self.handler chatTitle];
}

- (void)cancelPicker {
	[self.handler cancelPicker];
}

@end
