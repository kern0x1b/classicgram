#import "TGStoryMessagePickerViewController.h"
#import "TGMessageService.h"
#import "TGStoryService.h"
#import "TGStoryMessagePickerDataSource.h"
#import "TGStoryMessagePickerScreen.h"
#import "TGClient.h"
#import "TGClient+Stories.h"
#import "TGClient+Notifications.h"
#import "TGStrings.h"
#import "TGSnackbar.h"
#import "TGChatService.h"

static const NSInteger kTGStoryMessagePickerHistoryLimit = 100;

@interface TGStoryMessagePickerViewController ()
@property (nonatomic, strong) TGStoryMessagePickerDataSource *source;
@property (nonatomic, assign) BOOL checkingPick;
@end

@implementation TGStoryMessagePickerViewController

- (instancetype)init {
	TGStoryMessagePickerDataSource *source = [[TGStoryMessagePickerDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGStoryMessagePickerScreenBuild(source); } style:TGStoryMessagePickerScreenStyle()];
	if (self) {
		self.source = source;
		__weak typeof(self) weakSelf = self;
		source.onPick = ^(int64_t messageId) {
			[weakSelf pickMessageId:messageId];
		};
		source.onCancel = ^{
			[weakSelf cancelPressed];
		};
	}
	return self;
}

- (void)viewDidLoad {
	self.source.chatTitle = [TGChatService titleForChatId:self.chatId];
	[super viewDidLoad];
	[self reload];
}

- (void)cancelPressed {
	[self dismissViewControllerAnimated:YES completion:nil];
}

- (void)reload {
	self.source.loaded = NO;
	[self refreshScreen];
	__weak typeof(self) weakSelf = self;
	[TGMessageService historyForChat:self.chatId limit:kTGStoryMessagePickerHistoryLimit
						   completion:^(NSArray *found) {
							   typeof(self) strongSelf = weakSelf;
							   if (strongSelf == nil)
								   return;
							   strongSelf.source.messages = [found isKindOfClass:NSArray.class]
									   ? [found reverseObjectEnumerator].allObjects
									   : @[];
							   strongSelf.source.loaded = YES;
							   [strongSelf refreshScreen];
						   }];
}

- (void)pickMessageId:(int64_t)messageId {
	if (self.checkingPick)
		return;
	self.checkingPick = YES;
	__weak typeof(self) weakSelf = self;
	[TGStoryService messageCanBeSharedInStory:messageId inChat:self.chatId
									  completion:^(BOOL canShare, TDError *error) {
										  typeof(self) strongSelf = weakSelf;
										  if (strongSelf == nil)
											  return;
										  strongSelf.checkingPick = NO;
										  if (error != nil || !canShare) {
											  [TGSnackbar showInView:strongSelf.view
																 text:TGStr_Story_Areas_MessageNotShareable()
															  seconds:3
															 onCommit:nil];
											  return;
										  }
										  void (^picked)(int64_t) = strongSelf.onPicked;
										  if (picked)
											  picked(messageId);
									  }];
}

@end
