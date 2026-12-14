#import "TGListBackground.h"
#import "TGOldChannelsViewController.h"
#import "TGOldChannelsListBridge.h"
#import "TGOldChannelsModels.h"
#import "TGOldChannelFields.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGChatService.h"
#import "TGSnackbar.h"
#import "TGTableRow.h"
#import "TGAlertView.h"

@interface TGOldChannelsViewController () <UIAlertViewDelegate, TGOldChannelsListHandler>
@property (nonatomic, strong) NSMutableSet *chosen;
@property (nonatomic, assign) BOOL leaving;
@property (nonatomic, strong) TGOldChannelsListBridge *list;
@end

@implementation TGOldChannelsViewController

- (instancetype)init {
	TGOldChannelsListBridge *list = [[TGOldChannelsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_list = list;
		list.handler = self;
		_chosen = [NSMutableSet set];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self updateLeaveButton];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)refreshScreen {
	[super refreshScreen];
	[self updateLeaveButton];
}

- (NSString *)leaveButtonTitle {
	NSInteger count = (NSInteger)self.chosen.count;
	return TGStr_OldChannels_LeaveCommunities(count);
}

- (void)updateLeaveButton {
	if (!self.chosen.count) {
		self.navigationItem.rightBarButtonItem = nil;
		return;
	}
	UIButton *leave = [TGIcons headerButtonWithTitle:[self leaveButtonTitle] bold:YES
											  target:self
											  action:@selector(leaveChosen)];
	self.navigationItem.rightBarButtonItem =
		[[UIBarButtonItem alloc] initWithCustomView:leave];
}

- (void)loadModelsWithCompletion:(void (^)(TGOldChannelsModels *container, NSError *error))completion {
	TGOldChannelsModels *container = [[TGOldChannelsModels alloc] init];
	container.models = self.chats;
	completion(container, nil);
}

- (BOOL)isSelectedModel:(NSDictionary *)model {
	return [self.chosen containsObject:@(TGOldChannelId(model[@"id"]))];
}

- (void)selectModel:(NSDictionary *)model {
	long long identifier = TGOldChannelId(model[@"id"]);
	if (!identifier)
		return;
	[self toggleChatId:@(identifier)];
}

- (void)toggleChatId:(NSNumber *)chatId {
	if ([self.chosen containsObject:chatId])
		[self.chosen removeObject:chatId];
	else
		[self.chosen addObject:chatId];
	[self refreshScreen];
}

- (void)leaveChosen {
	if (self.leaving || !self.chosen.count)
		return;
	TGAlertView *confirm = [TGAlertView alloc];
	confirm = [confirm initWithTitle:[self leaveButtonTitle]
							 message:nil
							delegate:self
				   cancelButtonTitle:TGStr_Common_Cancel()
				   otherButtonTitles:TGStr_PeerInfo_AlertLeaveAction(), nil];
	confirm.tag = 501;
	[confirm show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag != 501)
		return;
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	[self performLeaveChosen];
}

- (void)performLeaveChosen {
	if (self.leaving || !self.chosen.count)
		return;
	self.leaving = YES;
	__block NSInteger remaining = (NSInteger)self.chosen.count;
	__block BOOL anyFailed = NO;
	__weak typeof(self) weakSelf = self;
	for (NSNumber *chatId in [self.chosen allObjects]) {
		[TGChatService leaveChatWithChatId:[chatId longLongValue]
									  completion:^(__unused TDOk *ok, TDError *error) {
										  TGOldChannelsViewController *strongSelf = weakSelf;
										  if (error)
											  anyFailed = YES;
										  remaining--;
										  if (remaining > 0 || !strongSelf)
											  return;
										  strongSelf.leaving = NO;
										  if (anyFailed) {
											  [TGSnackbar showInView:strongSelf.navigationController.view
																 text:TGStr_Toast_CouldNotLeaveChats()
															  seconds:2
															 onCommit:nil];
											  return;
										  }
										  if (strongSelf.onLeft)
											  strongSelf.onLeft();
										  [strongSelf.navigationController popViewControllerAnimated:YES];
									  }];
	}
}

@end
