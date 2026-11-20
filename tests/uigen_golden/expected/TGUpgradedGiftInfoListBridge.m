#import "TGUpgradedGiftInfoListBridge.h"
#import "TGUpgradedGiftInfoFields.h"

@implementation TGUpgradedGiftInfoListItem

@end

@implementation TGUpgradedGiftInfoListBridge

- (TGUpgradedGiftInfoContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSArray *model in self.models) {
		TGUpgradedGiftInfoListItem *item = [[TGUpgradedGiftInfoListItem alloc] init];
		item.model = model;
		item.detail = TGUpgradedGiftInfoDetail(model);
		item.isDisclosure = TGUpgradedGiftInfoIsDisclosure(model);
		item.isPlain = TGUpgradedGiftInfoIsPlain(model);
		item.position = (long long)position;
		item.title = TGUpgradedGiftInfoTitle(model);
		[items addObject:item];
		position++;
	}
	TGUpgradedGiftInfoContent *content = [[TGUpgradedGiftInfoContent alloc] init];
	content.gifts = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGUpgradedGiftInfoListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGUpgradedGiftInfoItem>)item {
	[self.handler selectModel:((TGUpgradedGiftInfoListItem *)item).model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

@end
