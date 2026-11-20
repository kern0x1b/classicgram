#import "TGGiftPremiumListBridge.h"
#import "TGGiftPremiumFields.h"

@implementation TGGiftPremiumListItem

@end

@implementation TGGiftPremiumListBridge

- (TGGiftPremiumContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGGiftPremiumListItem *item = [[TGGiftPremiumListItem alloc] init];
		item.model = model;
		item.detail = TGGiftPremiumDetail(model[@"detail"]);
		item.identifier = TGGiftPremiumIdentifier(model[@"identifier"]);
		item.isSelected = TGGiftPremiumIsSelected(model[@"isSelected"]);
		item.title = TGGiftPremiumTitle(model[@"title"]);
		[items addObject:item];
	}
	TGGiftPremiumContent *content = [[TGGiftPremiumContent alloc] init];
	content.tiers = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGGiftPremiumListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGGiftPremiumItem>)item {
	[self.handler selectModel:((TGGiftPremiumListItem *)item).model];
}

- (NSString *)tierHeader {
	return [self.handler tierHeader];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (BOOL)hasOptions {
	return [self.handler hasOptions];
}

- (BOOL)canSend {
	return [self.handler canSend];
}

- (NSString *)messageText {
	return [self.handler messageText];
}

- (void)send {
	[self.handler send];
}

@end
