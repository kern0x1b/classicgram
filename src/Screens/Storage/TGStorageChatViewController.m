#import "TGStorageChatViewController.h"
#import "TGStorageChatDataSource.h"
#import "TGStorageChatScreen.h"

@interface TGStorageChatViewController ()
@property (nonatomic, strong) TGStorageChatDataSource *source;
@end

@implementation TGStorageChatViewController

- (instancetype)initWithChatId:(int64_t)chatId chatTitle:(NSString *)chatTitle bytes:(long long)bytes didChange:(void (^)(void))didChange {
	TGStorageChatDataSource *source = [[TGStorageChatDataSource alloc] init];
	source.chatId = chatId;
	source.chatTitle = chatTitle;
	source.bytes = bytes;
	source.didChange = didChange;
	self = [super initWithBuilder:^{ return TGStorageChatScreenBuild(source); } style:TGStorageChatScreenStyle()];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self.source reload];
}

@end
