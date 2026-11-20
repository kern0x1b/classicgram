#import "TGGroupPermissionsListBridge.h"
#import "TGGroupPermissionTitle.h"

@implementation TGGroupPermissionsListItem

@end

@implementation TGGroupPermissionsListBridge

- (TGGroupPermissionsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGGroupPermissionsListItem *item = [[TGGroupPermissionsListItem alloc] init];
		item.model = model;
		item.selected = [self.handler isSelectedModel:model];
		item.key = TGGroupPermissionKey(model[@"key"]);
		item.title = TGGroupPermissionTitle(model[@"key"]);
		[items addObject:item];
	}
	TGGroupPermissionsContent *content = [[TGGroupPermissionsContent alloc] init];
	content.permissions = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGGroupPermissionsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)toggleItem:(id<TGGroupPermissionsItem>)item on:(BOOL)on {
	[self.handler setModel:((TGGroupPermissionsListItem *)item).model on:on];
}

- (void)commit:(void (^)(NSError *error))completion {
	[self.handler commit:completion];
}

@end
