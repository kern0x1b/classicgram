#import "TGWebBrowserSettingsListBridge.h"
#import "TDWebDomainException.h"
#import "TDWebBrowserSettings.h"
#import "TGWebBrowserSettingsFields.h"
#import "TGWebBrowserExceptionRows.h"

@implementation TGWebBrowserSettingsListItem

@end

@implementation TGWebBrowserSettingsListBridge

- (TGWebBrowserSettingsContent *)content {
	TGWebBrowserSettingsContent *content = [[TGWebBrowserSettingsContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.externalRowsModels.count];
		NSUInteger position = 0;
		for (TDWebDomainException *model in self.externalRowsModels) {
			TGWebBrowserSettingsListItem *item = [[TGWebBrowserSettingsListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = TGWebBrowserExceptionDetail(model);
			item.rowId = (long long)position;
			item.title = model.domain;
			item.url = TGWebBrowserExceptionRemovalURL(model);
			[items addObject:item];
			position++;
		}
		content.externalRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.inAppRowsModels.count];
		NSUInteger position = 0;
		for (TDWebDomainException *model in self.inAppRowsModels) {
			TGWebBrowserSettingsListItem *item = [[TGWebBrowserSettingsListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = TGWebBrowserExceptionDetail(model);
			item.rowId = (long long)position;
			item.title = model.domain;
			item.url = TGWebBrowserExceptionRemovalURL(model);
			[items addObject:item];
			position++;
		}
		content.inAppRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGWebBrowserSettingsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.externalRowsModels = error ? nil : modelsByList[@"externalRows"];
		strongSelf.inAppRowsModels = error ? nil : modelsByList[@"inAppRows"];
		completion(error);
	}];
}

- (void)removeItem:(id<TGWebBrowserSettingsItem>)item {
	TGWebBrowserSettingsListItem *listItem = (TGWebBrowserSettingsListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler removeExternalRowsModel:(TDWebDomainException *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler removeInAppRowsModel:(TDWebDomainException *)listItem.model];
}

- (BOOL)opensLinksExternally {
	return [self.handler opensLinksExternally];
}

- (NSString *)inAppHeader {
	return [self.handler inAppHeader];
}

- (NSString *)inAppFooter {
	return [self.handler inAppFooter];
}

- (NSString *)externalHeader {
	return [self.handler externalHeader];
}

- (BOOL)hasExceptions {
	return [self.handler hasExceptions];
}

- (void)addException {
	[self.handler addException];
}

- (void)deleteAllExceptions {
	[self.handler deleteAllExceptions];
}

- (void)setOpensLinksExternally:(BOOL)value completion:(void (^)(BOOL success))completion {
	[self.handler setOpensLinksExternally:value completion:completion];
}

@end
