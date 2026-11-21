#import "TGNotificationsListBridge.h"
#import "TGNotificationsFields.h"

@implementation TGNotificationsListItem

@end

@implementation TGNotificationsListBridge

- (TGNotificationsContent *)content {
	TGNotificationsContent *content = [[TGNotificationsContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.badgeRowsModels.count];
		for (NSDictionary *model in self.badgeRowsModels) {
			TGNotificationsListItem *item = [[TGNotificationsListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.choiceCurrent = TGNotificationsInt(model[@"choiceCurrent"]);
			item.detail = TGNotificationsText(model[@"detail"]);
			item.isDisclosure = TGNotificationsBool(model[@"isDisclosure"]);
			item.isPoll = TGNotificationsBool(model[@"isPoll"]);
			item.isSource = TGNotificationsBool(model[@"isSource"]);
			item.isSwitch = TGNotificationsBool(model[@"isSwitch"]);
			item.rowId = TGNotificationsIdentifier(model[@"id"]);
			item.title = TGNotificationsText(model[@"title"]);
			item.value = TGNotificationsBool(model[@"value"]);
			[items addObject:item];
		}
		content.badgeRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.channelRowsModels.count];
		for (NSDictionary *model in self.channelRowsModels) {
			TGNotificationsListItem *item = [[TGNotificationsListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.choiceCurrent = TGNotificationsInt(model[@"choiceCurrent"]);
			item.detail = TGNotificationsText(model[@"detail"]);
			item.isDisclosure = TGNotificationsBool(model[@"isDisclosure"]);
			item.isPoll = TGNotificationsBool(model[@"isPoll"]);
			item.isSource = TGNotificationsBool(model[@"isSource"]);
			item.isSwitch = TGNotificationsBool(model[@"isSwitch"]);
			item.rowId = TGNotificationsIdentifier(model[@"id"]);
			item.title = TGNotificationsText(model[@"title"]);
			item.value = TGNotificationsBool(model[@"value"]);
			[items addObject:item];
		}
		content.channelRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.contactRowsModels.count];
		for (NSDictionary *model in self.contactRowsModels) {
			TGNotificationsListItem *item = [[TGNotificationsListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.choiceCurrent = TGNotificationsInt(model[@"choiceCurrent"]);
			item.detail = TGNotificationsText(model[@"detail"]);
			item.isDisclosure = TGNotificationsBool(model[@"isDisclosure"]);
			item.isPoll = TGNotificationsBool(model[@"isPoll"]);
			item.isSource = TGNotificationsBool(model[@"isSource"]);
			item.isSwitch = TGNotificationsBool(model[@"isSwitch"]);
			item.rowId = TGNotificationsIdentifier(model[@"id"]);
			item.title = TGNotificationsText(model[@"title"]);
			item.value = TGNotificationsBool(model[@"value"]);
			[items addObject:item];
		}
		content.contactRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.groupRowsModels.count];
		for (NSDictionary *model in self.groupRowsModels) {
			TGNotificationsListItem *item = [[TGNotificationsListItem alloc] init];
			item.model = model;
			item.listIndex = 3;
			item.choiceCurrent = TGNotificationsInt(model[@"choiceCurrent"]);
			item.detail = TGNotificationsText(model[@"detail"]);
			item.isDisclosure = TGNotificationsBool(model[@"isDisclosure"]);
			item.isPoll = TGNotificationsBool(model[@"isPoll"]);
			item.isSource = TGNotificationsBool(model[@"isSource"]);
			item.isSwitch = TGNotificationsBool(model[@"isSwitch"]);
			item.rowId = TGNotificationsIdentifier(model[@"id"]);
			item.title = TGNotificationsText(model[@"title"]);
			item.value = TGNotificationsBool(model[@"value"]);
			[items addObject:item];
		}
		content.groupRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.inAppRowsModels.count];
		for (NSDictionary *model in self.inAppRowsModels) {
			TGNotificationsListItem *item = [[TGNotificationsListItem alloc] init];
			item.model = model;
			item.listIndex = 4;
			item.choiceCurrent = TGNotificationsInt(model[@"choiceCurrent"]);
			item.detail = TGNotificationsText(model[@"detail"]);
			item.isDisclosure = TGNotificationsBool(model[@"isDisclosure"]);
			item.isPoll = TGNotificationsBool(model[@"isPoll"]);
			item.isSource = TGNotificationsBool(model[@"isSource"]);
			item.isSwitch = TGNotificationsBool(model[@"isSwitch"]);
			item.rowId = TGNotificationsIdentifier(model[@"id"]);
			item.title = TGNotificationsText(model[@"title"]);
			item.value = TGNotificationsBool(model[@"value"]);
			[items addObject:item];
		}
		content.inAppRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.privateRowsModels.count];
		for (NSDictionary *model in self.privateRowsModels) {
			TGNotificationsListItem *item = [[TGNotificationsListItem alloc] init];
			item.model = model;
			item.listIndex = 5;
			item.choiceCurrent = TGNotificationsInt(model[@"choiceCurrent"]);
			item.detail = TGNotificationsText(model[@"detail"]);
			item.isDisclosure = TGNotificationsBool(model[@"isDisclosure"]);
			item.isPoll = TGNotificationsBool(model[@"isPoll"]);
			item.isSource = TGNotificationsBool(model[@"isSource"]);
			item.isSwitch = TGNotificationsBool(model[@"isSwitch"]);
			item.rowId = TGNotificationsIdentifier(model[@"id"]);
			item.title = TGNotificationsText(model[@"title"]);
			item.value = TGNotificationsBool(model[@"value"]);
			[items addObject:item];
		}
		content.privateRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.reactionRowsModels.count];
		for (NSDictionary *model in self.reactionRowsModels) {
			TGNotificationsListItem *item = [[TGNotificationsListItem alloc] init];
			item.model = model;
			item.listIndex = 6;
			item.choiceCurrent = TGNotificationsInt(model[@"choiceCurrent"]);
			item.detail = TGNotificationsText(model[@"detail"]);
			item.isDisclosure = TGNotificationsBool(model[@"isDisclosure"]);
			item.isPoll = TGNotificationsBool(model[@"isPoll"]);
			item.isSource = TGNotificationsBool(model[@"isSource"]);
			item.isSwitch = TGNotificationsBool(model[@"isSwitch"]);
			item.rowId = TGNotificationsIdentifier(model[@"id"]);
			item.title = TGNotificationsText(model[@"title"]);
			item.value = TGNotificationsBool(model[@"value"]);
			[items addObject:item];
		}
		content.reactionRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.soundRowsModels.count];
		for (NSDictionary *model in self.soundRowsModels) {
			TGNotificationsListItem *item = [[TGNotificationsListItem alloc] init];
			item.model = model;
			item.listIndex = 7;
			item.choiceCurrent = TGNotificationsInt(model[@"choiceCurrent"]);
			item.detail = TGNotificationsText(model[@"detail"]);
			item.isDisclosure = TGNotificationsBool(model[@"isDisclosure"]);
			item.isPoll = TGNotificationsBool(model[@"isPoll"]);
			item.isSource = TGNotificationsBool(model[@"isSource"]);
			item.isSwitch = TGNotificationsBool(model[@"isSwitch"]);
			item.rowId = TGNotificationsIdentifier(model[@"id"]);
			item.title = TGNotificationsText(model[@"title"]);
			item.value = TGNotificationsBool(model[@"value"]);
			[items addObject:item];
		}
		content.soundRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.storiesRowsModels.count];
		for (NSDictionary *model in self.storiesRowsModels) {
			TGNotificationsListItem *item = [[TGNotificationsListItem alloc] init];
			item.model = model;
			item.listIndex = 8;
			item.choiceCurrent = TGNotificationsInt(model[@"choiceCurrent"]);
			item.detail = TGNotificationsText(model[@"detail"]);
			item.isDisclosure = TGNotificationsBool(model[@"isDisclosure"]);
			item.isPoll = TGNotificationsBool(model[@"isPoll"]);
			item.isSource = TGNotificationsBool(model[@"isSource"]);
			item.isSwitch = TGNotificationsBool(model[@"isSwitch"]);
			item.rowId = TGNotificationsIdentifier(model[@"id"]);
			item.title = TGNotificationsText(model[@"title"]);
			item.value = TGNotificationsBool(model[@"value"]);
			[items addObject:item];
		}
		content.storiesRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGNotificationsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.badgeRowsModels = error ? nil : modelsByList[@"badgeRows"];
		strongSelf.channelRowsModels = error ? nil : modelsByList[@"channelRows"];
		strongSelf.contactRowsModels = error ? nil : modelsByList[@"contactRows"];
		strongSelf.groupRowsModels = error ? nil : modelsByList[@"groupRows"];
		strongSelf.inAppRowsModels = error ? nil : modelsByList[@"inAppRows"];
		strongSelf.privateRowsModels = error ? nil : modelsByList[@"privateRows"];
		strongSelf.reactionRowsModels = error ? nil : modelsByList[@"reactionRows"];
		strongSelf.soundRowsModels = error ? nil : modelsByList[@"soundRows"];
		strongSelf.storiesRowsModels = error ? nil : modelsByList[@"storiesRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGNotificationsItem>)item {
	TGNotificationsListItem *listItem = (TGNotificationsListItem *)item;
	if (listItem.listIndex == 1)
		[self.handler selectChannelRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 3)
		[self.handler selectGroupRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 5)
		[self.handler selectPrivateRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 7)
		[self.handler selectSoundRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 8)
		[self.handler selectStoriesRowsModel:(NSDictionary *)listItem.model];
}

- (void)toggleItem:(id<TGNotificationsItem>)item on:(BOOL)on {
	TGNotificationsListItem *listItem = (TGNotificationsListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler setBadgeRowsModel:(NSDictionary *)listItem.model on:on];
	else if (listItem.listIndex == 1)
		[self.handler setChannelRowsModel:(NSDictionary *)listItem.model on:on];
	else if (listItem.listIndex == 2)
		[self.handler setContactRowsModel:(NSDictionary *)listItem.model on:on];
	else if (listItem.listIndex == 3)
		[self.handler setGroupRowsModel:(NSDictionary *)listItem.model on:on];
	else if (listItem.listIndex == 4)
		[self.handler setInAppRowsModel:(NSDictionary *)listItem.model on:on];
	else if (listItem.listIndex == 5)
		[self.handler setPrivateRowsModel:(NSDictionary *)listItem.model on:on];
	else if (listItem.listIndex == 6)
		[self.handler setReactionRowsModel:(NSDictionary *)listItem.model on:on];
}

- (void)resetAllNotificationsWithCompletion:(void (^)(BOOL success))completion {
	[self.handler resetAllNotificationsWithCompletion:completion];
}

- (void)setPollVoteSource:(NSInteger)value {
	[self.handler setPollVoteSource:value];
}

- (void)setReactionSource:(NSInteger)value {
	[self.handler setReactionSource:value];
}

@end
