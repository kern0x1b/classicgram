#import "TGStoryStatisticsListBridge.h"
#import "TGStatisticsGraphRowModel.h"

@implementation TGStoryStatisticsListItem

@end

@implementation TGStoryStatisticsListBridge

- (TGStoryStatisticsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGStatisticsGraphRowModel *model in self.models) {
		TGStoryStatisticsListItem *item = [[TGStoryStatisticsListItem alloc] init];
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
	TGStoryStatisticsContent *content = [[TGStoryStatisticsContent alloc] init];
	content.rows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGStoryStatisticsListBridge *strongSelf = weakSelf;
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

- (BOOL)showEmpty {
	return [self.handler showEmpty];
}

@end
