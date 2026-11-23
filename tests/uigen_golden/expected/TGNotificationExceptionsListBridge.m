#import "TGNotificationExceptionsListBridge.h"
#import "TGNotificationExceptionFields.h"

@implementation TGNotificationExceptionsListItem

@end

@implementation TGNotificationExceptionsListBridge

- (TGNotificationExceptionsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGNotificationExceptionsListItem *item = [[TGNotificationExceptionsListItem alloc] init];
		item.model = model;
		item.chatId = TGNotificationExceptionId(model[@"id"]);
		item.detail = TGNotificationExceptionDetail(model[@"muted"], model[@"showPreview"], model[@"customSound"], model[@"stories"]);
		item.title = TGNotificationExceptionTitle(model[@"title"]);
		[items addObject:item];
	}
	TGNotificationExceptionsContent *content = [[TGNotificationExceptionsContent alloc] init];
	content.exceptions = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGNotificationExceptionsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGNotificationExceptionsItem>)item {
	[self.handler selectModel:((TGNotificationExceptionsListItem *)item).model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSString *)exceptionsFooter {
	return [self.handler exceptionsFooter];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (BOOL)loadFailedNotice {
	return [self.handler loadFailedNotice];
}

- (void)removeExceptionAt:(NSInteger)value {
	[self.handler removeExceptionAt:value];
}

@end
