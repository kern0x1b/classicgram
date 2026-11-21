#import "TGProxyListBridge.h"
#import "TGProxyFields.h"

@implementation TGProxyListItem

@end

@implementation TGProxyListBridge

- (TGProxyContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGProxyListItem *item = [[TGProxyListItem alloc] init];
		item.model = model;
		item.checked = TGProxyChecked(model[@"checked"]);
		item.identifier = TGProxyIdentifier(model[@"identifier"]);
		item.isDirect = TGProxyIsDirect(model[@"isDirect"]);
		item.isProxy = TGProxyIsProxy(model[@"isProxy"]);
		item.removable = TGProxyRemovable(model[@"removable"]);
		item.subtitle = TGProxySubtitle(model[@"subtitle"]);
		item.title = TGProxyTitle(model[@"title"]);
		[items addObject:item];
	}
	TGProxyContent *content = [[TGProxyContent alloc] init];
	content.proxyRows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGProxyListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGProxyItem>)item {
	[self.handler selectModel:((TGProxyListItem *)item).model];
}

- (void)longPressItem:(id<TGProxyItem>)item {
	[self.handler longPressModel:((TGProxyListItem *)item).model];
}

- (void)removeItem:(id<TGProxyItem>)item {
	[self.handler removeModel:((TGProxyListItem *)item).model];
}

- (BOOL)hasPasteboardLink {
	return [self.handler hasPasteboardLink];
}

- (NSString *)proxiesFooter {
	return [self.handler proxiesFooter];
}

- (NSString *)statusDetail {
	return [self.handler statusDetail];
}

- (NSString *)statusText {
	return [self.handler statusText];
}

- (void)addTapped {
	[self.handler addTapped];
}

- (void)pasteTapped {
	[self.handler pasteTapped];
}

- (void)scanTapped {
	[self.handler scanTapped];
}

@end
