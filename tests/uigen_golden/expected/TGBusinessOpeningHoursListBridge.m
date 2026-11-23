#import "TGBusinessOpeningHoursListBridge.h"
#import "TGBusinessHoursRowModel.h"

@implementation TGBusinessOpeningHoursListItem

@end

@implementation TGBusinessOpeningHoursListBridge

- (TGBusinessOpeningHoursContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGBusinessHoursRowModel *model in self.models) {
		TGBusinessOpeningHoursListItem *item = [[TGBusinessOpeningHoursListItem alloc] init];
		item.model = model;
		item.dayIndex = model.dayIndex;
		item.detail = model.detail;
		item.field = model.field;
		item.identifier = model.identifier;
		item.interactive = model.interactive;
		item.isDay = model.isDay;
		item.isField = model.isField;
		item.isPicker = model.isPicker;
		item.minute = model.minute;
		item.open = model.open;
		item.plainDay = model.plainDay;
		item.title = model.title;
		[items addObject:item];
	}
	TGBusinessOpeningHoursContent *content = [[TGBusinessOpeningHoursContent alloc] init];
	content.days = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGBusinessOpeningHoursListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGBusinessOpeningHoursItem>)item {
	[self.handler selectModel:((TGBusinessOpeningHoursListItem *)item).model];
}

- (void)toggleItem:(id<TGBusinessOpeningHoursItem>)item on:(BOOL)on {
	[self.handler setModel:((TGBusinessOpeningHoursListItem *)item).model on:on];
}

- (void)changeItem:(id<TGBusinessOpeningHoursItem>)item value:(NSInteger)value {
	[self.handler changeModel:((TGBusinessOpeningHoursListItem *)item).model value:value];
}

- (NSString *)timeZoneId {
	return [self.handler timeZoneId];
}

- (NSString *)footerText {
	return [self.handler footerText];
}

- (BOOL)editable {
	return [self.handler editable];
}

- (BOOL)readOnly {
	return [self.handler readOnly];
}

- (BOOL)saveEnabled {
	return [self.handler saveEnabled];
}

- (void)openTimeZonePicker {
	[self.handler openTimeZonePicker];
}

- (void)save {
	[self.handler save];
}

@end
