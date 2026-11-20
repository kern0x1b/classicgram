#import "TGGiftPremiumListBridge.h"
#import "TGGiftPremiumFields.h"

@implementation TGGiftPremiumListItem

@end

@implementation TGGiftPremiumListBridge

- (TGGiftPremiumContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (TDPremiumGiftPaymentOption *model in self.models) {
		TGGiftPremiumListItem *item = [[TGGiftPremiumListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.detail = TGGiftPremiumDetail(model);
		item.rowId = (NSInteger)position;
		item.title = TGGiftPremiumTitle(model);
		[items addObject:item];
		position++;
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

- (BOOL)canSend {
	return [self.handler canSend];
}

- (BOOL)hasOptions {
	return [self.handler hasOptions];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (NSString *)messageText {
	return [self.handler messageText];
}

- (NSString *)tierHeader {
	return [self.handler tierHeader];
}

- (void)send {
	[self.handler send];
}

- (void)setMessageText:(NSString *)value {
	[self.handler setMessageText:value];
}

@end
