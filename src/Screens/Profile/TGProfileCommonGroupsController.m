#import "TDError.h"
#import "TGProfileCommonGroupsController.h"
#import "TGCommonGroupsDataSource.h"
#import "TGCommonGroupsScreen.h"
#import "TGClient+Contacts.h"
#import "TGChatViewController.h"
#import "TGProfileStyle.h"

@interface TGProfileCommonGroupsController ()
@property (nonatomic, strong) TGCommonGroupsDataSource *source;
@end

@implementation TGProfileCommonGroupsController

- (instancetype)init {
	TGCommonGroupsDataSource *source = [[TGCommonGroupsDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGCommonGroupsScreenBuild(source); } style:TGCommonGroupsScreenStyle()];
	if (self) {
		self.source = source;
		__weak typeof(self) weakSelf = self;
		source.onPick = ^(NSDictionary *chat) {
			[weakSelf openChat:chat];
		};
	}
	return self;
}

- (void)viewDidLoad {
	[self syncSource];
	[super viewDidLoad];
	if (!self.chats.count)
		[self reload];
}

- (void)syncSource {
	self.source.chats = self.chats;
	self.source.loaded = self.loaded;
	self.source.loadFailed = self.loadFailed;
}

- (void)reload {
	if (!self.userId)
		return;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] groupsInCommonWithUser:self.userId completion:^(NSArray *chats, TDError *error) {
		TGProfileCommonGroupsController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loadFailed = ![chats isKindOfClass:[NSArray class]];
		strongSelf.loaded = YES;
		strongSelf.chats = [chats isKindOfClass:[NSArray class]] ? chats : @[];
		[strongSelf syncSource];
		[strongSelf refreshScreen];
	}];
}

- (void)openChat:(NSDictionary *)raw {
	int64_t chatId = TGProfileInt64(raw[@"id"]);
	if (!chatId)
		return;
	TGChatViewController *chat = [[TGChatViewController alloc] init];
	chat.chatId = chatId;
	chat.chatTitle = TGProfileText(raw[@"title"]) ?: @"";
	[self.navigationController pushViewController:chat animated:YES];
}

@end
