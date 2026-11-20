#import "TGTopicInfoListBridge.h"
#import "TGTopicInfoFields.h"

@implementation TGTopicInfoListItem

@end

@implementation TGTopicInfoListBridge

- (TGTopicInfoContent *)content {
	TGTopicInfoContent *content = [[TGTopicInfoContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.detailRowsModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.detailRowsModels) {
			TGTopicInfoListItem *item = [[TGTopicInfoListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = TGTopicInfoDetail(model[@"detail"]);
			item.isEmpty = TGTopicInfoFlag(model[@"isEmpty"]);
			item.isRecent = TGTopicInfoFlag(model[@"isRecent"]);
			item.rowId = (long long)position;
			item.title = TGTopicInfoTitle(model[@"title"]);
			[items addObject:item];
			position++;
		}
		content.detailRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.recentRowsModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.recentRowsModels) {
			TGTopicInfoListItem *item = [[TGTopicInfoListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = TGTopicInfoDetail(model[@"detail"]);
			item.isEmpty = TGTopicInfoFlag(model[@"isEmpty"]);
			item.isRecent = TGTopicInfoFlag(model[@"isRecent"]);
			item.rowId = (long long)position;
			item.title = TGTopicInfoTitle(model[@"title"]);
			[items addObject:item];
			position++;
		}
		content.recentRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGTopicInfoListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.detailRowsModels = error ? nil : modelsByList[@"detailRows"];
		strongSelf.recentRowsModels = error ? nil : modelsByList[@"recentRows"];
		completion(error);
	}];
}

- (BOOL)canPinMessages {
	return [self.handler canPinMessages];
}

- (void)unpinAll {
	[self.handler unpinAll];
}

@end
