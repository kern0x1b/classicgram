#import "TGAgeVerificationDataSource.h"
#import "TGChatViewController.h"
#import "TGClient.h"
#import "TGSettingsService.h"
#import "TDError.h"
#import "TGAlertView.h"
#import "TGFriendlyError.h"
#import "TGStrings.h"
#import "TGTableScreenController.h"

@interface TGAgeVerificationDataSource ()
@property (nonatomic, assign) BOOL requestingChat;
@end

@implementation TGAgeVerificationDataSource

- (NSString *)botUsername {
	return [TGSettingsService ageVerificationBotUsername];
}

- (NSInteger)minAge {
	return [TGSettingsService ageVerificationMinAge];
}

- (BOOL)hasBotUsername {
	return self.botUsername.length > 0;
}

- (void)verifyPressed {
	if (!self.hasBotUsername || !self.controller.navigationController || self.requestingChat)
		return;
	self.requestingChat = YES;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService chatWithUsername:self.botUsername
							 completion:^(int64_t chatId, NSString *title, TDError *error) {
								 TGAgeVerificationDataSource *strongSelf = weakSelf;
								 if (!strongSelf)
									 return;
								 strongSelf.requestingChat = NO;
								 if (error) {
									 [[[TGAlertView alloc] initWithTitle:@"" message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
									 return;
								 }
								 TGChatViewController *chat = [[TGChatViewController alloc] init];
								 chat.chatId = chatId;
								 chat.chatTitle = title;
								 [strongSelf.controller.navigationController pushViewController:chat animated:YES];
							 }];
}

@end
