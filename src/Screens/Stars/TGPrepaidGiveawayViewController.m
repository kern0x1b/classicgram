#import "TGPrepaidGiveawayViewController.h"
#import "TGPrepaidGiveawayEditorViewController.h"
#import "TGPrepaidGiveawaysListBridge.h"
#import "TGPrepaidGiveawaysModels.h"
#import "TDLib.h"

@interface TGPrepaidGiveawayViewController () <TGPrepaidGiveawaysListHandler>
@property (nonatomic, strong) TGPrepaidGiveawaysListBridge *list;
- (void)removeGiveawayWithId:(long long)giveawayId;
@end

@implementation TGPrepaidGiveawayViewController {
	int64_t _chatId;
	NSArray<TDPrepaidGiveaway *> *_giveaways;
}

- (instancetype)initWithChatId:(int64_t)chatId giveaways:(NSArray<TDPrepaidGiveaway *> *)giveaways {
	TGPrepaidGiveawaysListBridge *list = [[TGPrepaidGiveawaysListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	_list = list;
	list.handler = self;
	_chatId = chatId;
	_giveaways = giveaways;
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGPrepaidGiveawaysModels *container, NSError *error))completion {
	TGPrepaidGiveawaysModels *container = [[TGPrepaidGiveawaysModels alloc] init];
	container.models = _giveaways;
	completion(container, nil);
}

- (void)selectModel:(TDPrepaidGiveaway *)giveaway {
	[self openGiveaway:giveaway];
}

- (void)openGiveaway:(TDPrepaidGiveaway *)giveaway {
	TGPrepaidGiveawayEditorViewController *editor = [[TGPrepaidGiveawayEditorViewController alloc] init];
	editor.chatId = _chatId;
	editor.giveaway = giveaway;
	__weak typeof(self) weakSelf = self;
	editor.onLaunched = ^(long long giveawayId) {
		[weakSelf removeGiveawayWithId:giveawayId];
	};
	[self.navigationController pushViewController:editor animated:YES];
}

- (void)removeGiveawayWithId:(long long)giveawayId {
	NSMutableArray *remaining = [NSMutableArray arrayWithCapacity:_giveaways.count];
	for (TDPrepaidGiveaway *giveaway in _giveaways) {
		if (giveaway.identifier != giveawayId)
			[remaining addObject:giveaway];
	}
	_giveaways = remaining;
	self.list.models = remaining;
	[self refreshScreen];
}

@end
