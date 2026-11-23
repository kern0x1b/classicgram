#import "TGPollOptionVotersListBridge.h"
#import "TGPollOptionVoterFields.h"

@implementation TGPollOptionVotersListItem

@end

@implementation TGPollOptionVotersListBridge

- (TGPollOptionVotersContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSDictionary *model in self.models) {
		TGPollOptionVotersListItem *item = [[TGPollOptionVotersListItem alloc] init];
		item.model = model;
		item.chatId = TGPollOptionVoterChatId(model[@"id"]);
		item.isChat = TGPollOptionVoterIsChat(model[@"id"]);
		item.isUser = TGPollOptionVoterIsUser(model[@"id"]);
		item.position = (long long)position;
		item.title = TGPollOptionVoterName(model[@"name"]);
		item.userId = TGPollOptionVoterUserId(model[@"id"]);
		[items addObject:item];
		position++;
	}
	TGPollOptionVotersContent *content = [[TGPollOptionVotersContent alloc] init];
	content.voters = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGPollOptionVotersListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (BOOL)didFail {
	return [self.handler didFail];
}

- (BOOL)canLoadMore {
	return [self.handler canLoadMore];
}

- (void)loadFirstPage {
	[self.handler loadFirstPage];
}

- (void)loadMoreVoters {
	[self.handler loadMoreVoters];
}

@end
