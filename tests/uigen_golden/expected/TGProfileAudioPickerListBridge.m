#import "TGProfileAudioPickerListBridge.h"
#import "TGProfileAudioPickerFields.h"

@implementation TGProfileAudioPickerListItem

@end

@implementation TGProfileAudioPickerListBridge

- (TGProfileAudioPickerContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSDictionary *model in self.models) {
		TGProfileAudioPickerListItem *item = [[TGProfileAudioPickerListItem alloc] init];
		item.model = model;
		item.position = (long long)position;
		item.subtitle = TGProfileAudioPickerSubtitle(model[@"subtitle"], model[@"downloading"]);
		item.title = TGProfileAudioPickerTitle(model[@"title"]);
		[items addObject:item];
		position++;
	}
	TGProfileAudioPickerContent *content = [[TGProfileAudioPickerContent alloc] init];
	content.audios = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGProfileAudioPickerListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGProfileAudioPickerItem>)item {
	[self.handler selectModel:((TGProfileAudioPickerListItem *)item).model];
}

- (NSString *)pickerFooter {
	return [self.handler pickerFooter];
}

@end
