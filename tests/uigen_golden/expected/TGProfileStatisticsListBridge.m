#import "TGProfileStatisticsListBridge.h"
#import "TGStatisticsRowModel.h"

@implementation TGProfileStatisticsListItem

@end

@implementation TGProfileStatisticsListBridge

- (TGProfileStatisticsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGStatisticsRowModel *model in self.models) {
		TGProfileStatisticsListItem *item = [[TGProfileStatisticsListItem alloc] init];
		item.model = model;
		item.count = model.count;
		item.detail = model.detail;
		item.fraction = model.fraction;
		item.identifier = model.identifier;
		item.isChart = model.isChart;
		item.isError = model.isError;
		item.isPersonPlain = model.isPersonPlain;
		item.isPersonTap = model.isPersonTap;
		item.isPosterPlain = model.isPosterPlain;
		item.isPosterTap = model.isPosterTap;
		item.isRecent = model.isRecent;
		item.isValue = model.isValue;
		item.leftDate = model.leftDate;
		item.name = model.name;
		item.points = model.points;
		item.rightDate = model.rightDate;
		item.sectionTitle = model.sectionTitle;
		item.subtitle = model.subtitle;
		item.title = model.title;
		item.userId = model.userId;
		[items addObject:item];
	}
	TGProfileStatisticsContent *content = [[TGProfileStatisticsContent alloc] init];
	content.rows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGProfileStatisticsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGProfileStatisticsItem>)item {
	[self.handler selectModel:((TGProfileStatisticsListItem *)item).model];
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

- (NSInteger)modeIndex {
	return [self.handler modeIndex];
}

- (NSArray *)modeTitles {
	return [self.handler modeTitles];
}

- (BOOL)showEmpty {
	return [self.handler showEmpty];
}

- (void)selectMode:(NSInteger)value {
	[self.handler selectMode:value];
}

@end
