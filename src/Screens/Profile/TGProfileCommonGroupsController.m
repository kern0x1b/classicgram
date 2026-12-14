#import "TDError.h"
#import "TGProfileCommonGroupsController.h"
#import "TGCommonGroupsListBridge.h"
#import "TGCommonGroupsModels.h"
#import "TGContactsService.h"
#import "TGChatViewController.h"
#import "TGProfileStyle.h"
#import "TGListLoadFailure.h"

@interface TGProfileCommonGroupsController () <TGCommonGroupsListHandler>
@property (nonatomic, strong) TGCommonGroupsListBridge *list;
@end

@implementation TGProfileCommonGroupsController

- (instancetype)init {
	TGCommonGroupsListBridge *list = [[TGCommonGroupsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGCommonGroupsModels *container, NSError *error))completion {
	if (self.chats.count) {
		TGCommonGroupsModels *container = [[TGCommonGroupsModels alloc] init];
		container.models = self.chats;
		completion(container, nil);
		return;
	}
	if (!self.userId) {
		completion(nil, [NSError errorWithDomain:@"TGProfileCommonGroups" code:0 userInfo:nil]);
		return;
	}
	[TGContactsService groupsInCommonWithUser:self.userId completion:^(NSArray *chats, TDError *error) {
		if (error || ![chats isKindOfClass:[NSArray class]]) {
			completion(nil, [NSError errorWithDomain:@"TGProfileCommonGroups" code:error ? error.code : 0 userInfo:nil]);
			return;
		}
		TGCommonGroupsModels *container = [[TGCommonGroupsModels alloc] init];
		container.models = chats;
		completion(container, nil);
	}];
}

- (BOOL)loadFailedNotice {
	return TGListShowsLoadFailureNotice(self.list.loadFailed, self.list.models.count);
}

- (void)selectModel:(NSDictionary *)raw {
	int64_t chatId = TGProfileInt64(raw[@"id"]);
	if (!chatId)
		return;
	TGChatViewController *chat = [[TGChatViewController alloc] init];
	chat.chatId = chatId;
	chat.chatTitle = TGProfileText(raw[@"title"]);
	[self.navigationController pushViewController:chat animated:YES];
}

@end
