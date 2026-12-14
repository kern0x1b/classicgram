#import "TGMessageStatisticsListBridge.h"
#import "TGStatisticsGraphRowModel.h"

@implementation TGMessageStatisticsListItem

@end

@implementation TGMessageStatisticsListBridge

- (TGMessageStatisticsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGStatisticsGraphRowModel *model in self.models) {
		TGMessageStatisticsListItem *item = [[TGMessageStatisticsListItem alloc] init];
		item.model = model;
		item.identifier = model.identifier;
		item.isChart = model.isChart;
		item.isError = model.isError;
		item.isTitle = model.isTitle;
		item.leftDate = model.leftDate;
		item.points = model.points;
		item.rightDate = model.rightDate;
		item.title = model.title;
		[items addObject:item];
	}
	TGMessageStatisticsContent *content = [[TGMessageStatisticsContent alloc] init];
	content.rows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGMessageStatisticsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (NSString *)loadError {
	return [self.handler loadError];
}

- (BOOL)loading {
	return [self.handler loading];
}

- (BOOL)didFail {
	return [self.handler didFail];
}

@end
