#import "TGAgeVerificationViewController.h"
#import "TGAgeVerificationDataSource.h"
#import "TGChatViewController.h"
#import "TGSettingsService.h"
#import "TDError.h"
#import "TGAlertView.h"
#import "TGFriendlyError.h"
#import "TGStrings.h"

@interface TGAgeVerificationViewController ()
@property (nonatomic, strong) TGAgeVerificationDataSource *source;
@property (nonatomic, assign) BOOL requestingChat;
@end

@implementation TGAgeVerificationViewController

- (instancetype)init {
	TGAgeVerificationDataSource *source = [[TGAgeVerificationDataSource alloc] init];
	source.botUsername = [TGSettingsService ageVerificationBotUsername];
	source.minAge = [TGSettingsService ageVerificationMinAge];
	self = [super initWithBridge:source];
	if (self) {
		self.source = source;
		__weak typeof(self) weakSelf = self;
		source.onVerify = ^(NSString *username) {
			[weakSelf verifyWithUsername:username];
		};
	}
	return self;
}

- (void)verifyWithUsername:(NSString *)username {
	if (self.requestingChat || !self.navigationController)
		return;
	self.requestingChat = YES;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService chatWithUsername:username completion:^(int64_t chatId, NSString *title, TDError *error) {
		TGAgeVerificationViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.requestingChat = NO;
		if (error) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Toast_CouldNotOpenLink() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
			return;
		}
		TGChatViewController *chat = [[TGChatViewController alloc] init];
		chat.chatId = chatId;
		chat.chatTitle = title;
		[strongSelf.navigationController pushViewController:chat animated:YES];
	}];
}

@end
