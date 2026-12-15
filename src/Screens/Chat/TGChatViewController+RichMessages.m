#import "TDError.h"
#import "TGMessageModel.h"
#import "TDLib.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Messages.h"
#import "TGFriendlyError.h"
#import "TGMessageService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGEmoji.h"
#import "TGInstantViewController.h"
#import "TGMessageInfoViewController.h"
#import "TGActionSheet.h"
#import "TGLinkPreviewView.h"
#import "TGClient+Bots.h"
#import "TGBotService.h"
#import "TGWebLinkService.h"
#import "TGChatService.h"
#import "TGContactsService.h"
#import "TGInviteLinkService.h"
#import "TGSettingsService.h"
#import "TGAccountInfoService.h"
#import "TGChatDerivation.h"
#import "TGBotStartLink.h"
#import "TGClient+MessageContent.h"
#import "TGClient+WebLinks.h"
#import "TGWebLinkDerivation.h"
#import "TGChatSummary.h"
#import "TGClient+Search.h"
#import "TGClient+Contacts.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Translation.h"
#import "TGStickerCatalogService.h"
#import "TGStickersViewController.h"
#import "TGRichText.h"
#import "TGUpgradedGiftInfoViewController.h"
#import "TGPremiumViewController.h"
#import "TGClient+Channels.h"
#import "TGProfileBoostsViewController.h"
#import "TGStarsViewController.h"
#import "TGAlertView.h"
#import "TGWebViewController.h"
#import "TGTheme.h"
#import "TGMessageRowCell.h"
#import "TGClient+Account.h"
#import "TGSessionsViewController.h"
#import "TGPrivacyViewController.h"
#import "TGFolderListViewController.h"
#import "TGEditProfileViewController.h"
#import "TGAppLanguageViewController.h"
#import "TGAppearanceViewController.h"
#import "TGDataViewController.h"
#import "TGNotificationSettingsViewController.h"
#import "TGWebBrowserSettingsViewController.h"
#import "TGQRCodeViewController.h"
#import "TGProfileService.h"

@implementation TGChatViewController (RichMessages)
- (void)openInstantView:(NSString *)url {
	[self openInstantView:url fallbackURL:nil];
}

- (void)openInstantView:(NSString *)url fallbackURL:(NSString *)fallbackURL {
	if (!url.length)
		return;
	TGInstantViewController *reader = [[TGInstantViewController alloc] init];
	reader.url = url;
	reader.fallbackUrl = fallbackURL;
	[self.navigationController pushViewController:reader animated:YES];
}

- (void)pushRichMessageReaderWithBlocks:(NSArray *)blocks title:(NSString *)title {
	TGInstantViewController *reader = [[TGInstantViewController alloc] init];
	reader.presetBlocks = blocks;
	reader.readerTitle = title.length ? title : TGStr_Attachment_Article();
	[self.navigationController pushViewController:reader animated:YES];
}

- (void)openRichMessage:(TGMessagePresentation *)m {
	NSArray *blocks = m.richMessageBlocks;
	NSString *title = m.richTitle;

	if (m.richMessageIsFull || ![m.messageId isKindOfClass:NSNumber.class]) {
		[self pushRichMessageReaderWithBlocks:blocks title:title];
		return;
	}

	int64_t messageId = m.message.identifier;
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService fullRichMessageWithChatId:self.chatId messageId:messageId
									  completion:^(TDRichMessage *full, TDError *error) {
										  TGChatViewController *strongSelf = weakSelf;
										  if (!strongSelf)
											  return;
										  if (error) {
											  [strongSelf showAlertTitle:TGStr_Alert_Title_Chat_CouldNotOpenArticle() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
											  return;
										  }
										  [strongSelf pushRichMessageReaderWithBlocks:(full.blocks.count ? full.blocks : blocks) title:title];
									  }];
}
@end
