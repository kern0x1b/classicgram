#import "TGPrepaidGiveawaysListBridge.h"
#import "TDPrepaidGiveaway.h"
#import "TGPrepaidGiveawayFields.h"

@implementation TGPrepaidGiveawaysListItem

@end

@implementation TGPrepaidGiveawaysListBridge

- (TGPrepaidGiveawaysContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TDPrepaidGiveaway *model in self.models) {
		TGPrepaidGiveawaysListItem *item = [[TGPrepaidGiveawaysListItem alloc] init];
		item.model = model;
		item.detail = TGPrepaidGiveawayDetail(model.prize, model.winnerCount);
		item.giveawayId = model.identifier;
		item.title = TGPrepaidGiveawayTitle(model.prize, model.winnerCount);
		[items addObject:item];
	}
	TGPrepaidGiveawaysContent *content = [[TGPrepaidGiveawaysContent alloc] init];
	content.giveaways = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGPrepaidGiveawaysListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGPrepaidGiveawaysItem>)item {
	[self.handler selectModel:((TGPrepaidGiveawaysListItem *)item).model];
}

@end
