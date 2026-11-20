#import "TGSessionDetailListBridge.h"
#import "TGSessionDetailFields.h"

@implementation TGSessionDetailListItem

@end

@implementation TGSessionDetailListBridge

- (TGSessionDetailContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGSessionDetailListItem *item = [[TGSessionDetailListItem alloc] init];
		item.model = model;
		item.detail = TGSessionDetailDetail(model);
		item.identifier = TGSessionDetailIdentifier(model[@"identifier"]);
		item.title = TGSessionDetailTitle(model);
		[items addObject:item];
	}
	TGSessionDetailContent *content = [[TGSessionDetailContent alloc] init];
	content.infoRows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGSessionDetailListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (BOOL)canAcceptCalls {
	return [self.handler canAcceptCalls];
}

- (BOOL)canAcceptSecrets {
	return [self.handler canAcceptSecrets];
}

- (BOOL)isOtherDevice {
	return [self.handler isOtherDevice];
}

- (BOOL)isUnconfirmed {
	return [self.handler isUnconfirmed];
}

- (NSString *)unconfirmedFooter {
	return [self.handler unconfirmedFooter];
}

- (void)confirmSession {
	[self.handler confirmSession];
}

- (void)confirmTerminate {
	[self.handler confirmTerminate];
}

- (void)setAcceptsCalls:(BOOL)value {
	[self.handler setAcceptsCalls:value];
}

- (void)setAcceptsSecrets:(BOOL)value {
	[self.handler setAcceptsSecrets:value];
}

@end
