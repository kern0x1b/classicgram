#import "TGSessionsListBridge.h"
#import "TDSession.h"
#import "TGSessionFields.h"

@implementation TGSessionsListItem

@end

@implementation TGSessionsListBridge

- (TGSessionsContent *)content {
	TGSessionsContent *content = [[TGSessionsContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.currentRowsModels.count];
		for (TDSession *model in self.currentRowsModels) {
			TGSessionsListItem *item = [[TGSessionsListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.confirmed = TGSessionConfirmed(model);
			item.identifier = model.identifier;
			item.subtitle = TGSessionSubtitle(model);
			item.title = TGSessionTitle(model);
			item.unconfirmed = TGSessionUnconfirmed(model);
			[items addObject:item];
		}
		content.currentRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.otherRowsModels.count];
		for (TDSession *model in self.otherRowsModels) {
			TGSessionsListItem *item = [[TGSessionsListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.confirmed = TGSessionConfirmed(model);
			item.identifier = model.identifier;
			item.subtitle = TGSessionSubtitle(model);
			item.title = TGSessionTitle(model);
			item.unconfirmed = TGSessionUnconfirmed(model);
			[items addObject:item];
		}
		content.otherRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGSessionsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.currentRowsModels = error ? nil : modelsByList[@"currentRows"];
		strongSelf.otherRowsModels = error ? nil : modelsByList[@"otherRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGSessionsItem>)item {
	TGSessionsListItem *listItem = (TGSessionsListItem *)item;
	if (listItem.listIndex == 1)
		[self.handler selectOtherRowsModel:(TDSession *)listItem.model];
}

- (BOOL)hasCurrent {
	return [self.handler hasCurrent];
}

- (BOOL)hasOthers {
	return [self.handler hasOthers];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (BOOL)loadFailed {
	return [self.handler loadFailed];
}

- (BOOL)isLoaded {
	return [self.handler isLoaded];
}

- (NSString *)othersTitle {
	return [self.handler othersTitle];
}

- (NSString *)ttlTitle {
	return [self.handler ttlTitle];
}

- (void)confirmTerminateAll {
	[self.handler confirmTerminateAll];
}

- (void)scanLoginCode {
	[self.handler scanLoginCode];
}

- (void)showTtlPicker {
	[self.handler showTtlPicker];
}

- (void)terminateRowAt:(NSInteger)value {
	[self.handler terminateRowAt:value];
}

@end
