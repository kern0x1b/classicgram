#import "TGCallDetailListBridge.h"
#import "TGCallsDetailFields.h"

@implementation TGCallDetailListItem

@end

@implementation TGCallDetailListBridge

- (TGCallDetailContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (TGCallHistoryItem *model in self.models) {
		TGCallDetailListItem *item = [[TGCallDetailListItem alloc] init];
		item.model = model;
		item.answered = TGCallsDetailCallAnswered(model);
		item.arrow = TGCallsDetailCallImage(model);
		item.dateText = TGCallsDetailCallDate(model);
		item.missed = TGCallsDetailCallMissed(model);
		item.position = (long long)position;
		item.title = TGCallsDetailCallTitle(model);
		[items addObject:item];
		position++;
	}
	TGCallDetailContent *content = [[TGCallDetailContent alloc] init];
	content.calls = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGCallDetailListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (NSString *)peerName {
	return [self.handler peerName];
}

- (NSString *)kindText {
	return [self.handler kindText];
}

- (NSString *)callsHeader {
	return [self.handler callsHeader];
}

- (long long)userId {
	return [self.handler userId];
}

- (void)confirmCall {
	[self.handler confirmCall];
}

- (void)openConversation {
	[self.handler openConversation];
}

- (void)openProfile {
	[self.handler openProfile];
}

@end
