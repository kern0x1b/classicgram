#import "TGSearchCalendarListBridge.h"
#import "TGSearchCalendarFields.h"

@implementation TGSearchCalendarListItem

@end

@implementation TGSearchCalendarListBridge

- (TGSearchCalendarContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSDictionary *model in self.models) {
		TGSearchCalendarListItem *item = [[TGSearchCalendarListItem alloc] init];
		item.model = model;
		item.detail = TGSearchCalendarDayDetail(model);
		item.position = (long long)position;
		item.title = TGSearchCalendarDayTitle(model);
		[items addObject:item];
		position++;
	}
	TGSearchCalendarContent *content = [[TGSearchCalendarContent alloc] init];
	content.days = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGSearchCalendarListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGSearchCalendarItem>)item {
	[self.handler selectModel:((TGSearchCalendarListItem *)item).model];
}

@end
