#import "TGSnackbar.h"
#import "TGAccountDerivation.h"
#import "TGImageStaging.h"
#import "TDLib.h"
#import "TGGroupedCaption.h"
#import "TGListBackground.h"
#import "TGActionSheet.h"
#import "TGSettingValueText.h"
#import "TGFriendlyError.h"
#import "TGAccountSettingsViewController.h"
#import "TGAccountSettingsContent.h"
#import "TGAccountUsernamesViewController.h"
#import "TGImageDecode.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGNotificationCatalog.h"
#import "TGNotificationManager.h"
#import "TGEmoji.h"
#import "RootViewController.h"
#import "TGTheme.h"
#import "TGDeviceViewController.h"
#import "TGWebBrowserSettingsViewController.h"
#import "TGDevice.h"
#import "TGQRCodeViewController.h"
#import "TGProxyViewController.h"
#import "TGPrivacyViewController.h"
#import "TGColourViewController.h"
#import "TGEmojiStatusPickerViewController.h"
#import "TGPremiumViewController.h"
#import "TGClient+Premium.h"
#import "TGProfileAudioViewController.h"
#import "TGPrivacyViewController.h"
#import "TGTabBar.h"
#import "TGClient+ChatList.h"
#import "TGClient+Account.h"
#import "TGUserStatusDerivation.h"
#import "TGClient+Notifications.h"
#import "TGClient+Contacts.h"
#import "TGAccountInfoService.h"
#import "TGChatService.h"
#import "TGContactsService.h"
#import "TGSettingsService.h"
#import "TGCapabilities.h"
#import "TGAccountManager.h"
#import "TGPhoneFormat.h"
#import "TGIcons.h"
#import <QuartzCore/QuartzCore.h>
#import "UIView+SafeTint.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGResendCountdown.h"
#import "TGImageRender.h"
#import "TGAccountSettingsViewControllerInternal.h"

@implementation TGAccountSettingsViewController (PersonalChannel)

- (void)showPersonalChatSheet {
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService suitablePersonalChatsWithCompletion:^(NSArray *chats, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.isViewLoaded || !strongSelf.view.window)
			return;
		if (error != nil) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotLoadPersonalChats()
						   seconds:2
						  onCommit:nil];
			return;
		}
		NSMutableArray *picks = [NSMutableArray array];
		for (id chat in ([chats isKindOfClass:[NSArray class]] ? chats : @[])) {
			if (![chat isKindOfClass:[NSDictionary class]])
				continue;
			[picks addObject:chat];
			if (picks.count >= 8)
				break;
		}
		[strongSelf showPersonalChatSheetWithPicks:picks];
	}];
}

- (void)showPersonalChatSheetWithPicks:(NSArray *)picks {
	self.chatPicks = picks;

	NSMutableArray *titles = [NSMutableArray array];
	for (NSDictionary *chat in picks) {
		NSString *title = [chat[@"title"] isKindOfClass:[NSString class]]
			? chat[@"title"]
			: TGStr_ChatList_UnnamedChat();
		[titles addObject:title];
	}
	[titles addObject:TGStr_Stickers_SuggestNone()];
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Settings_PersonalChannelItem()
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 13;
	[self showSheet:sheet forRow:@"personal_channel"];
}

- (void)setPersonalChatFromPickAtIndex:(NSInteger)index {
	__weak typeof(self) weakSelf = self;
	int64_t chatId = 0;
	if ((NSUInteger)index < self.chatPicks.count) {
		NSDictionary *chat = self.chatPicks[index];
		chatId = [chat[@"id"] longLongValue];
	}
	[TGAccountInfoService setPersonalChatWithChatId:chatId completion:^(__unused TDOk *ok, TDError *error) {
		if (!error)
			[weakSelf reload];
		else
			[weakSelf reportResult:NO title:TGStr_Settings_PersonalChannelItem() success:nil
						   failure:TGStr_Settings_TelegramWouldNotFeatureThatChat()];
	}];
}

@end
