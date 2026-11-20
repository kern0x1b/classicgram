#import "TGGiftValueInfoListBridge.h"
#import "TGGiftValueFields.h"

@implementation TGGiftValueInfoListItem

@end

@implementation TGGiftValueInfoListBridge

- (TGGiftValueInfoContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSArray *model in self.models) {
		TGGiftValueInfoListItem *item = [[TGGiftValueInfoListItem alloc] init];
		item.model = model;
		item.detail = TGGiftValueDetail(model);
		item.isFragment = TGGiftValueIsFragment(model);
		item.isPlain = TGGiftValueIsPlain(model);
		item.position = (long long)position;
		item.title = TGGiftValueTitle(model);
		[items addObject:item];
		position++;
	}
	TGGiftValueInfoContent *content = [[TGGiftValueInfoContent alloc] init];
	content.values = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGGiftValueInfoListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGGiftValueInfoItem>)item {
	[self.handler selectModel:((TGGiftValueInfoListItem *)item).model];
}

@end
