#import "TGConnectedWebsitesListBridge.h"
#import "TGConnectedWebsitesItem.h"

@implementation TGConnectedWebsitesListItem

@end

@implementation TGConnectedWebsitesListBridge

- (TGConnectedWebsitesContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGConnectedWebsitesItem *model in self.models) {
		TGConnectedWebsitesListItem *item = [[TGConnectedWebsitesListItem alloc] init];
		item.model = model;
		item.siteId = model.siteId;
		item.subtitle = model.detailText;
		item.title = model.titleText;
		[items addObject:item];
	}
	TGConnectedWebsitesContent *content = [[TGConnectedWebsitesContent alloc] init];
	content.sites = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGConnectedWebsitesListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (NSString *)headerText {
	return [self.handler headerText];
}

- (NSString *)footerText {
	return [self.handler footerText];
}

- (BOOL)hasWebsites {
	return [self.handler hasWebsites];
}

- (void)disconnectAllWithCompletion:(void (^)(BOOL success))completion {
	[self.handler disconnectAllWithCompletion:completion];
}

- (void)disconnectSiteAt:(NSInteger)value {
	[self.handler disconnectSiteAt:value];
}

@end
