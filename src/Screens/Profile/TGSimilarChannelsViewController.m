#import "TGSimilarChannelsViewController.h"
#import "TGSimilarChannelsDataSource.h"
#import "TGSimilarChannelsScreen.h"

@interface TGSimilarChannelsViewController ()
@property (nonatomic, strong) TGSimilarChannelsDataSource *source;
@end

@implementation TGSimilarChannelsViewController

- (instancetype)init {
	TGSimilarChannelsDataSource *source = [[TGSimilarChannelsDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGSimilarChannelsScreenBuild(source); } style:TGSimilarChannelsScreenStyle()];
	if (self) {
		self.source = source;
		__weak typeof(self) weakSelf = self;
		source.onPick = ^(NSDictionary *chat) {
			[weakSelf pickChat:chat];
		};
	}
	return self;
}

- (void)viewDidLoad {
	[self syncSource];
	[super viewDidLoad];
}

- (void)syncSource {
	self.source.chats = self.chats;
	self.source.total = self.total;
}

- (void)pickChat:(NSDictionary *)chat {
	void (^pick)(NSDictionary *) = self.onPick;
	[self.navigationController popViewControllerAnimated:YES];
	if (pick)
		pick(chat);
}

@end
