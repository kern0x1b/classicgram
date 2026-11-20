#import "TGDeviceListBridge.h"
#import "TGDeviceFields.h"

@implementation TGDeviceListItem

@end

@implementation TGDeviceListBridge

- (TGDeviceContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGDeviceListItem *item = [[TGDeviceListItem alloc] init];
		item.model = model;
		item.detail = TGDeviceDetail(model[@"detail"]);
		item.identifier = TGDeviceIdentifier(model[@"identifier"]);
		item.title = TGDeviceTitle(model[@"title"]);
		[items addObject:item];
	}
	TGDeviceContent *content = [[TGDeviceContent alloc] init];
	content.capabilities = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGDeviceListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (NSString *)modelName {
	return [self.handler modelName];
}

- (NSString *)machine {
	return [self.handler machine];
}

- (NSString *)chipAndMemory {
	return [self.handler chipAndMemory];
}

- (NSString *)screenText {
	return [self.handler screenText];
}

- (NSString *)systemVersion {
	return [self.handler systemVersion];
}

- (NSString *)freeSpaceText {
	return [self.handler freeSpaceText];
}

- (NSString *)tierName {
	return [self.handler tierName];
}

- (NSString *)featuresFooter {
	return [self.handler featuresFooter];
}

@end
