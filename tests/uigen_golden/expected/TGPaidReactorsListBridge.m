#import "TGPaidReactorsListBridge.h"
#import "TGReactionModels.h"
#import "TGPaidReactorFields.h"

@implementation TGPaidReactorsListItem

@end

@implementation TGPaidReactorsListBridge

- (TGPaidReactorsContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (TGReactionReactor *model in self.models) {
		TGPaidReactorsListItem *item = [[TGPaidReactorsListItem alloc] init];
		item.model = model;
		item.chatId = TGPaidReactorChatId(model.senderId);
		item.isChat = TGPaidReactorIsChat(model.senderId);
		item.isOther = TGPaidReactorIsOther(model.senderId);
		item.isUser = TGPaidReactorIsUser(model.senderId);
		item.position = (long long)position;
		item.subtitle = TGPaidReactorsStarText(model.stars);
		item.title = TGPaidReactorName(model.name);
		item.userId = TGPaidReactorUserId(model.senderId);
		[items addObject:item];
		position++;
	}
	TGPaidReactorsContent *content = [[TGPaidReactorsContent alloc] init];
	content.reactors = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGPaidReactorsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (NSString *)reactorsTitle {
	return [self.handler reactorsTitle];
}

- (void)close {
	[self.handler close];
}

@end
