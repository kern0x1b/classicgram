#import "TGCallsListBridge.h"
#import "TGCallsRowModel.h"
#import "TGCallsItem.h"

@implementation TGCallsListItem

@end

@implementation TGCallsListBridge

- (TGCallsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGCallsRowModel *model in self.models) {
		TGCallsListItem *item = [[TGCallsListItem alloc] init];
		item.model = model;
		item.group = model.group;
		item.photo = model.photo;
		item.userId = model.userId;
		[items addObject:item];
	}
	TGCallsContent *content = [[TGCallsContent alloc] init];
	content.groups = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGCallsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGCallsItem>)item {
	[self.handler selectModel:((TGCallsListItem *)item).model];
}

- (NSArray *)modeTitles {
	return [self.handler modeTitles];
}

- (NSInteger)modeIndex {
	return [self.handler modeIndex];
}

- (NSString *)clearTitle {
	return [self.handler clearTitle];
}

- (NSString *)rightTitle {
	return [self.handler rightTitle];
}

- (BOOL)hasCalls {
	return [self.handler hasCalls];
}

- (BOOL)isTabRoot {
	return [self.handler isTabRoot];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (BOOL)didFail {
	return [self.handler didFail];
}

- (NSString *)emptyText {
	return [self.handler emptyText];
}

- (BOOL)canLoadMore {
	return [self.handler canLoadMore];
}

- (void)clearHistoryTapped {
	[self.handler clearHistoryTapped];
}

- (void)loadMore {
	[self.handler loadMore];
}

- (void)rightPressed {
	[self.handler rightPressed];
}

- (void)selectMode:(NSInteger)value {
	[self.handler selectMode:value];
}

@end
