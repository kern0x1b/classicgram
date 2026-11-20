#import "TGBusinessMessageListBridge.h"
#import "TGBusinessMessageEnabledFields.h"
#import "TGBusinessMessageMessageFields.h"
#import "TGBusinessMessageRecipientsFields.h"
#import "TGBusinessMessageScheduleFields.h"

@implementation TGBusinessMessageListItem

@end

@implementation TGBusinessMessageListBridge

- (TGBusinessMessageContent *)content {
	TGBusinessMessageContent *content = [[TGBusinessMessageContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.enabledModels.count];
		for (TGBusinessMessageEnabledModel *model in self.enabledModels) {
			TGBusinessMessageListItem *item = [[TGBusinessMessageListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = TGBusinessMessageEnabledDetail(model[@"detail"]);
			item.identifier = TGBusinessMessageEnabledIdentifier(model[@"identifier"]);
			item.isDisclosure = TGBusinessMessageEnabledIsDisclosure(model[@"isDisclosure"]);
			item.isSwitch = TGBusinessMessageEnabledIsSwitch(model[@"isSwitch"]);
			item.isValue = TGBusinessMessageEnabledIsValue(model[@"isValue"]);
			item.on = TGBusinessMessageEnabledOn(model[@"on"]);
			item.title = TGBusinessMessageEnabledTitle(model[@"title"]);
			[items addObject:item];
		}
		content.enabled = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.messageModels.count];
		for (TGBusinessMessageMessageModel *model in self.messageModels) {
			TGBusinessMessageListItem *item = [[TGBusinessMessageListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = TGBusinessMessageMessageDetail(model[@"detail"]);
			item.identifier = TGBusinessMessageMessageIdentifier(model[@"identifier"]);
			item.isDisclosure = TGBusinessMessageMessageIsDisclosure(model[@"isDisclosure"]);
			item.isSwitch = TGBusinessMessageMessageIsSwitch(model[@"isSwitch"]);
			item.isValue = TGBusinessMessageMessageIsValue(model[@"isValue"]);
			item.on = TGBusinessMessageMessageOn(model[@"on"]);
			item.title = TGBusinessMessageMessageTitle(model[@"title"]);
			[items addObject:item];
		}
		content.message = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.recipientsModels.count];
		for (TGBusinessMessageRecipientsModel *model in self.recipientsModels) {
			TGBusinessMessageListItem *item = [[TGBusinessMessageListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.detail = TGBusinessMessageRecipientsDetail(model[@"detail"]);
			item.identifier = TGBusinessMessageRecipientsIdentifier(model[@"identifier"]);
			item.isDisclosure = TGBusinessMessageRecipientsIsDisclosure(model[@"isDisclosure"]);
			item.isSwitch = TGBusinessMessageRecipientsIsSwitch(model[@"isSwitch"]);
			item.isValue = TGBusinessMessageRecipientsIsValue(model[@"isValue"]);
			item.on = TGBusinessMessageRecipientsOn(model[@"on"]);
			item.title = TGBusinessMessageRecipientsTitle(model[@"title"]);
			[items addObject:item];
		}
		content.recipients = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.scheduleModels.count];
		for (TGBusinessMessageScheduleModel *model in self.scheduleModels) {
			TGBusinessMessageListItem *item = [[TGBusinessMessageListItem alloc] init];
			item.model = model;
			item.listIndex = 3;
			item.detail = TGBusinessMessageScheduleDetail(model[@"detail"]);
			item.identifier = TGBusinessMessageScheduleIdentifier(model[@"identifier"]);
			item.isDisclosure = TGBusinessMessageScheduleIsDisclosure(model[@"isDisclosure"]);
			item.isSwitch = TGBusinessMessageScheduleIsSwitch(model[@"isSwitch"]);
			item.isValue = TGBusinessMessageScheduleIsValue(model[@"isValue"]);
			item.on = TGBusinessMessageScheduleOn(model[@"on"]);
			item.title = TGBusinessMessageScheduleTitle(model[@"title"]);
			[items addObject:item];
		}
		content.schedule = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGBusinessMessageListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.enabledModels = error ? nil : modelsByList[@"enabled"];
		strongSelf.messageModels = error ? nil : modelsByList[@"message"];
		strongSelf.recipientsModels = error ? nil : modelsByList[@"recipients"];
		strongSelf.scheduleModels = error ? nil : modelsByList[@"schedule"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGBusinessMessageItem>)item {
	TGBusinessMessageListItem *listItem = (TGBusinessMessageListItem *)item;
	if (listItem.listIndex == 1)
		[self.handler selectMessageModel:(TGBusinessMessageMessageModel *)listItem.model];
	else if (listItem.listIndex == 3)
		[self.handler selectScheduleModel:(TGBusinessMessageScheduleModel *)listItem.model];
}

- (void)toggleItem:(id<TGBusinessMessageItem>)item on:(BOOL)on {
	TGBusinessMessageListItem *listItem = (TGBusinessMessageListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler setEnabledModel:(TGBusinessMessageEnabledModel *)listItem.model on:on];
	else if (listItem.listIndex == 2)
		[self.handler setRecipientsModel:(TGBusinessMessageRecipientsModel *)listItem.model on:on];
	else if (listItem.listIndex == 3)
		[self.handler setScheduleModel:(TGBusinessMessageScheduleModel *)listItem.model on:on];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSInteger)kind {
	return [self.handler kind];
}

- (BOOL)canSave {
	return [self.handler canSave];
}

- (BOOL)loaded {
	return [self.handler loaded];
}

- (BOOL)loadFailed {
	return [self.handler loadFailed];
}

- (NSString *)enabledFooter {
	return [self.handler enabledFooter];
}

- (NSString *)messageHeader {
	return [self.handler messageHeader];
}

- (NSString *)scheduleHeader {
	return [self.handler scheduleHeader];
}

- (void)save {
	[self.handler save];
}

@end
