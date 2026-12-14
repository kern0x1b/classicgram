#import "TGStoryMessagePickerViewController.h"
#import "TGStoryMessagePickerListBridge.h"
#import "TGStoryMessagePickerModels.h"
#import "TGMessagePresentation.h"
#import "TGMessageService.h"
#import "TGStoryService.h"
#import "TGClient.h"
#import "TGClient+Stories.h"
#import "TGClient+Notifications.h"
#import "TGStrings.h"
#import "TGSnackbar.h"
#import "TGChatService.h"
#import "UIViewController+TGListPopover.h"

static const NSInteger kTGStoryMessagePickerHistoryLimit = 100;

@interface TGStoryMessagePickerViewController () <TGStoryMessagePickerListHandler>
@property (nonatomic, strong) TGStoryMessagePickerListBridge *list;
@property (nonatomic, copy) NSString *chatTitleText;
@property (nonatomic, assign) BOOL checkingPick;
@end

@implementation TGStoryMessagePickerViewController

- (instancetype)init {
	TGStoryMessagePickerListBridge *list = [[TGStoryMessagePickerListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)viewDidLoad {
	self.chatTitleText = [TGChatService titleForChatId:self.chatId];
	self.title = self.chatTitleText;
	[super viewDidLoad];
}

- (NSString *)chatTitle {
	return self.chatTitleText;
}

- (void)cancelPicker {
	[self tg_dismissListControllerAnimated:YES completion:nil];
}

- (void)loadModelsWithCompletion:(void (^)(TGStoryMessagePickerModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGMessageService historyForChat:self.chatId limit:kTGStoryMessagePickerHistoryLimit
						   completion:^(NSArray *found) {
							   typeof(self) strongSelf = weakSelf;
							   if (strongSelf == nil)
								   return;
							   NSArray *messages = [found isKindOfClass:NSArray.class]
								   ? [found reverseObjectEnumerator].allObjects
								   : @[];
							   TGStoryMessagePickerModels *container = [[TGStoryMessagePickerModels alloc] init];
							   container.models = messages;
							   completion(container, nil);
						   }];
}

- (void)selectModel:(TGMessagePresentation *)model {
	NSNumber *messageId = model.messageId;
	if (![messageId isKindOfClass:NSNumber.class])
		return;
	[self pickMessageId:[messageId longLongValue]];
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
