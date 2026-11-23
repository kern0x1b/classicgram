#import "TGBusinessConnectedBotListBridge.h"
#import "TGBusinessBotToggleModel.h"

@implementation TGBusinessConnectedBotListItem

@end

@implementation TGBusinessConnectedBotListBridge

- (TGBusinessConnectedBotContent *)content {
	TGBusinessConnectedBotContent *content = [[TGBusinessConnectedBotContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.recipientsModels.count];
		for (TGBusinessBotToggleModel *model in self.recipientsModels) {
			TGBusinessConnectedBotListItem *item = [[TGBusinessConnectedBotListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.selected = [self.handler isSelectedRecipientsModel:model];
			item.identifier = model.identifier;
			item.title = model.title;
			[items addObject:item];
		}
		content.recipients = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.rightsModels.count];
		for (TGBusinessBotToggleModel *model in self.rightsModels) {
			TGBusinessConnectedBotListItem *item = [[TGBusinessConnectedBotListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.selected = [self.handler isSelectedRightsModel:model];
			item.identifier = model.identifier;
			item.title = model.title;
			[items addObject:item];
		}
		content.rights = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGBusinessConnectedBotListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.recipientsModels = error ? nil : modelsByList[@"recipients"];
		strongSelf.rightsModels = error ? nil : modelsByList[@"rights"];
		completion(error);
	}];
}

- (void)toggleItem:(id<TGBusinessConnectedBotItem>)item on:(BOOL)on {
	TGBusinessConnectedBotListItem *listItem = (TGBusinessConnectedBotListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler setRecipientsModel:(TGBusinessBotToggleModel *)listItem.model on:on];
	else if (listItem.listIndex == 1)
		[self.handler setRightsModel:(TGBusinessBotToggleModel *)listItem.model on:on];
}

- (NSString *)botDetail {
	return [self.handler botDetail];
}

- (BOOL)canSave {
	return [self.handler canSave];
}

- (BOOL)hasBot {
	return [self.handler hasBot];
}

- (void)askForBotUsername {
	[self.handler askForBotUsername];
}

- (void)confirmDisconnect {
	[self.handler confirmDisconnect];
}

- (void)save {
	[self.handler save];
}

@end
