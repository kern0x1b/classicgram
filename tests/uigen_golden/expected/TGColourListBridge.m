#import "TGColourListBridge.h"
#import "TGColourFields.h"
#import "TGColourSwatchRowData.h"

@implementation TGColourListItem

@end

@implementation TGColourListBridge

- (TGColourContent *)content {
	TGColourContent *content = [[TGColourContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.accentRowsModels.count];
		for (NSDictionary *model in self.accentRowsModels) {
			TGColourListItem *item = [[TGColourListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.selected = [self.handler isSelectedAccentRowsModel:model];
			item.identifier = TGColourIdentifier(model[@"identifier"]);
			item.rgb = TGColourRgb(model[@"rgb"]);
			item.title = TGColourTitle(model[@"colorId"]);
			[items addObject:item];
		}
		content.accentRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.profileRowsModels.count];
		for (NSDictionary *model in self.profileRowsModels) {
			TGColourListItem *item = [[TGColourListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.selected = [self.handler isSelectedProfileRowsModel:model];
			item.identifier = TGColourIdentifier(model[@"identifier"]);
			item.rgb = TGColourRgb(model[@"rgb"]);
			item.title = TGColourTitle(model[@"colorId"]);
			[items addObject:item];
		}
		content.profileRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGColourListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.accentRowsModels = error ? nil : modelsByList[@"accentRows"];
		strongSelf.profileRowsModels = error ? nil : modelsByList[@"profileRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGColourItem>)item {
	TGColourListItem *listItem = (TGColourListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectAccentRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectProfileRowsModel:(NSDictionary *)listItem.model];
}

- (NSString *)profileFooter {
	return [self.handler profileFooter];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

@end
