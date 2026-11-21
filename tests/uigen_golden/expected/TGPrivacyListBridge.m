#import "TGPrivacyListBridge.h"
#import "TGPrivacyRowModel.h"

@implementation TGPrivacyListItem

@end

@implementation TGPrivacyListBridge

- (TGPrivacyContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGPrivacyRowModel *model in self.models) {
		TGPrivacyListItem *item = [[TGPrivacyListItem alloc] init];
		item.model = model;
		item.current = model.current;
		item.detail = model.detail;
		item.enabled = model.enabled;
		item.identifier = model.identifier;
		item.isCloseFriends = model.isCloseFriends;
		item.isHiddenStories = model.isHiddenStories;
		item.isNewChats = model.isNewChats;
		item.isReadDate = model.isReadDate;
		item.isRule = model.isRule;
		item.isSensitive = model.isSensitive;
		item.on = model.on;
		item.setting = model.setting;
		item.title = model.title;
		[items addObject:item];
	}
	TGPrivacyContent *content = [[TGPrivacyContent alloc] init];
	content.rows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGPrivacyListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGPrivacyItem>)item {
	[self.handler selectModel:((TGPrivacyListItem *)item).model];
}

- (NSString *)passcodeText {
	return [self.handler passcodeText];
}

- (NSString *)twoStepText {
	return [self.handler twoStepText];
}

- (NSString *)loginEmailText {
	return [self.handler loginEmailText];
}

- (NSInteger)autoDeleteSeconds {
	return [self.handler autoDeleteSeconds];
}

- (NSInteger)accountTtlDays {
	return [self.handler accountTtlDays];
}

- (void)applyNewChatsFromEverybody:(NSInteger)value {
	[self.handler applyNewChatsFromEverybody:value];
}

- (void)applyReadDateShown:(BOOL)value {
	[self.handler applyReadDateShown:value];
}

- (void)chooseAccountTtl:(NSInteger)value {
	[self.handler chooseAccountTtl:value];
}

- (void)chooseAutoDelete:(NSInteger)value {
	[self.handler chooseAutoDelete:value];
}

- (void)confirmAccountDeletion {
	[self.handler confirmAccountDeletion];
}

- (void)openBlockedUsers {
	[self.handler openBlockedUsers];
}

- (void)openConnectedWebsites {
	[self.handler openConnectedWebsites];
}

- (void)openPasscode {
	[self.handler openPasscode];
}

- (void)openTwoStep {
	[self.handler openTwoStep];
}

- (void)setSensitiveContent:(BOOL)value {
	[self.handler setSensitiveContent:value];
}

- (void)startLoginEmail {
	[self.handler startLoginEmail];
}

@end
