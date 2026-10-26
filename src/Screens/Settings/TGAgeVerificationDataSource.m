#import "TGAgeVerificationDataSource.h"
#import "TGChatViewController.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGLocalization.h"
#import "TGTableScreenController.h"

@interface TGAgeVerificationDataSource ()
@property (nonatomic, assign) BOOL requestingChat;
@end

@implementation TGAgeVerificationDataSource

- (NSString *)botUsername {
	return [[TGClient shared] ageVerificationBotUsername];
}

- (NSString *)bodyText {
	NSInteger minAge = [[TGClient shared] ageVerificationMinAge];
	NSString *country = [[TGClient shared] ageVerificationCountry];
	NSString *format = TGL(@"AgeVerification.Text",
		@"To view sensitive content, you must confirm you are at least %ld years old.");
	if (country.length) {
		NSString *countryKey = [NSString stringWithFormat:@"AgeVerification.Text.%@", country];
		NSString *countryFormat = TGLocalizedString(countryKey, @"");
		if (countryFormat.length)
			format = countryFormat;
	}
	return [NSString stringWithFormat:format, (long)minAge];
}

- (BOOL)hasBotUsername {
	return self.botUsername.length > 0;
}

- (void)verifyPressed {
	if (!self.hasBotUsername || !self.controller.navigationController || self.requestingChat)
		return;
	self.requestingChat = YES;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] chatWithUsername:self.botUsername
							 completion:^(int64_t chatId, NSString *title) {
								 TGAgeVerificationDataSource *strongSelf = weakSelf;
								 if (!strongSelf)
									 return;
								 strongSelf.requestingChat = NO;
								 if (!chatId)
									 return;
								 TGChatViewController *chat = [[TGChatViewController alloc] init];
								 chat.chatId = chatId;
								 chat.chatTitle = title.length ? title : strongSelf.botUsername;
								 [strongSelf.controller.navigationController pushViewController:chat animated:YES];
							 }];
}

@end
