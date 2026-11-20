#import "TGBotCommandsListBridge.h"
#import "TGBotCommandFields.h"

@implementation TGBotCommandsListItem

@end

@implementation TGBotCommandsListBridge

- (TGBotCommandsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGBotCommandsListItem *item = [[TGBotCommandsListItem alloc] init];
		item.model = model;
		item.command = TGBotCommandName(model[@"command"]);
		item.subtitle = TGBotCommandDescription(model[@"description"]);
		item.title = TGBotCommandTitle(model[@"command"]);
		[items addObject:item];
	}
	TGBotCommandsContent *content = [[TGBotCommandsContent alloc] init];
	content.commands = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGBotCommandsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGBotCommandsItem>)item {
	[self.handler selectModel:((TGBotCommandsListItem *)item).model];
}

@end
