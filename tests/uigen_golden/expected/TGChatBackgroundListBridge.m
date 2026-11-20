#import "TGChatBackgroundListBridge.h"
#import "TGChatBackgroundFields.h"

@implementation TGChatBackgroundListItem

@end

@implementation TGChatBackgroundListBridge

- (TGChatBackgroundContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGChatBackgroundListItem *item = [[TGChatBackgroundListItem alloc] init];
		item.model = model;
		item.checked = TGChatBackgroundChecked(model[@"checked"]);
		item.identifier = TGChatBackgroundIdentifier(model[@"identifier"]);
		item.image = TGChatBackgroundImage(model[@"image"]);
		item.title = TGChatBackgroundTitle(model[@"title"]);
		[items addObject:item];
	}
	TGChatBackgroundContent *content = [[TGChatBackgroundContent alloc] init];
	content.backgroundRows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGChatBackgroundListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGChatBackgroundItem>)item {
	[self.handler selectModel:((TGChatBackgroundListItem *)item).model];
}

- (BOOL)backgroundsFailed {
	return [self.handler backgroundsFailed];
}

- (BOOL)backgroundsPending {
	return [self.handler backgroundsPending];
}

- (BOOL)blurred {
	return [self.handler blurred];
}

- (void)resetBackground {
	[self.handler resetBackground];
}

- (void)setBlurred:(BOOL)value {
	[self.handler setBlurred:value];
}

- (void)setCustomBackground {
	[self.handler setCustomBackground];
}

@end
