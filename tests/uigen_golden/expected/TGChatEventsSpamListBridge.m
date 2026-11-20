#import "TGChatEventsSpamListBridge.h"
#import "TGChatEventsSpamFields.h"

@implementation TGChatEventsSpamListItem

@end

@implementation TGChatEventsSpamListBridge

- (TGChatEventsSpamContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSDictionary *model in self.models) {
		TGChatEventsSpamListItem *item = [[TGChatEventsSpamListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.plain = TGChatEventsSpamIsPlain(model);
		item.reportable = TGChatEventsSpamIsReportable(model);
		item.rowId = (NSInteger)position;
		item.subtitle = TGChatEventsSpamSubtitle(model);
		item.title = TGChatEventsSpamTitle(model);
		[items addObject:item];
		position++;
	}
	TGChatEventsSpamContent *content = [[TGChatEventsSpamContent alloc] init];
	content.entries = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGChatEventsSpamListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGChatEventsSpamItem>)item {
	[self.handler selectModel:((TGChatEventsSpamListItem *)item).model];
}

- (BOOL)canReport {
	return [self.handler canReport];
}

- (void)reportPressed {
	[self.handler reportPressed];
}

@end
