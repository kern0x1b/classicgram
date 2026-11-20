#import "TGScheduledMessagesListBridge.h"
#import "TGScheduledMessageFields.h"

@implementation TGScheduledMessagesListItem

@end

@implementation TGScheduledMessagesListBridge

- (TGScheduledMessagesContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGScheduledMessagesListItem *item = [[TGScheduledMessagesListItem alloc] init];
		item.model = model;
		item.identifier = TGScheduledMessageIdentifier(model);
		item.subtitle = TGScheduledMessagePreview(model[@"scheduledPreview"]);
		item.title = TGScheduledMessageStamp(model);
		[items addObject:item];
	}
	TGScheduledMessagesContent *content = [[TGScheduledMessagesContent alloc] init];
	content.messages = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGScheduledMessagesListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGScheduledMessagesItem>)item {
	[self.handler selectModel:((TGScheduledMessagesListItem *)item).model];
}

- (NSString *)footerText {
	return [self.handler footerText];
}

@end
