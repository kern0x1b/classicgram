#import "TGMemberRightsListBridge.h"
#import "TGMemberRightsFields.h"

@implementation TGMemberRightsListItem

@end

@implementation TGMemberRightsListBridge

- (TGMemberRightsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSDictionary *model in self.models) {
		TGMemberRightsListItem *item = [[TGMemberRightsListItem alloc] init];
		item.model = model;
		item.key = TGMemberRightsRowKey(model[@"key"]);
		item.on = TGMemberRightsRowOn(model[@"on"]);
		item.title = TGMemberRightsRowTitle(model[@"title"]);
		[items addObject:item];
	}
	TGMemberRightsContent *content = [[TGMemberRightsContent alloc] init];
	content.rights = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGMemberRightsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)toggleItem:(id<TGMemberRightsItem>)item on:(BOOL)on {
	[self.handler setModel:((TGMemberRightsListItem *)item).model on:on];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSString *)rankFooter {
	return [self.handler rankFooter];
}

- (BOOL)showsRankSection {
	return [self.handler showsRankSection];
}

- (NSString *)customTitle {
	return [self.handler customTitle];
}

- (NSString *)rightsHeader {
	return [self.handler rightsHeader];
}

- (NSString *)rightsFooter {
	return [self.handler rightsFooter];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (BOOL)showsFailure {
	return [self.handler showsFailure];
}

- (BOOL)isEditable {
	return [self.handler isEditable];
}

- (NSString *)durationText {
	return [self.handler durationText];
}

- (NSString *)durationFooter {
	return [self.handler durationFooter];
}

- (BOOL)showsDurationSection {
	return [self.handler showsDurationSection];
}

- (NSString *)transferFooter {
	return [self.handler transferFooter];
}

- (BOOL)showsTransferSection {
	return [self.handler showsTransferSection];
}

- (BOOL)showsDone {
	return [self.handler showsDone];
}

- (BOOL)isSaveEnabled {
	return [self.handler isSaveEnabled];
}

- (BOOL)isReadOnly {
	return [self.handler isReadOnly];
}

- (void)chooseDuration {
	[self.handler chooseDuration];
}

- (void)save {
	[self.handler save];
}

- (void)setCustomTitle:(NSString *)value {
	[self.handler setCustomTitle:value];
}

- (void)transferOwnership {
	[self.handler transferOwnership];
}

@end
