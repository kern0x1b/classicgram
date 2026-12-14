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
#import "TGSnackbar.h"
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

@implementation TGChatViewController (OAuth)

- (void)presentOauthLoginForUrl:(NSString *)url {
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService oauthLinkInfoWithUrl:url completion:^(TDOauthLinkInfo *info, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error || !info) {
			[strongSelf showAlertTitle:TGStr_AuthConfirmation_LoginFail_Title()
							   message:TGFriendlyErrorText(error.message, TGStr_AuthConfirmation_LoginFail_TextUnknown())];
			return;
		}
		NSMutableArray *codes = [NSMutableArray array];
		for (NSString *code in info.matchCodes) {
			if (code.length)
				[codes addObject:code];
		}
		if (info.matchCodeFirst && codes.count > 0) {
			[strongSelf presentOauthMatchCodePickerForUrl:url info:info codes:codes];
			return;
		}
		[strongSelf presentOauthConfirmForUrl:url info:info matchCode:@""];
	}];
}

- (void)declineOauthRequestForUrl:(NSString *)url {
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService declineOauthRequestWithUrl:url completion:^(TDOk *result, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[strongSelf showAlertTitle:TGStr_AuthConfirmation_LoginFail_Title()
						   message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
	}];
}

- (void)presentOauthConfirmForUrl:(NSString *)url info:(TDOauthLinkInfo *)info matchCode:(NSString *)matchCode {
	NSString *domain = info.domain.length
		? info.domain
		: url;
	NSString *appName = info.verifiedAppName;
	NSMutableString *message = [NSMutableString string];
	if ([appName isKindOfClass:[NSString class]] && appName.length) {
		[message appendString:TGStr_Conversation_OpenBotLinkLogin(domain, appName)];
	} else {
		[message appendString:TGStr_AuthConfirmation_Title(domain)];
	}
	NSString *platform = info.platform;
	NSString *location = info.location;
	if ([platform isKindOfClass:[NSString class]] && platform.length) {
		[message appendFormat:@"\n\n%@", platform];
		if ([location isKindOfClass:[NSString class]] && location.length)
			[message appendFormat:@", %@", location];
	}

	__weak typeof(self) weakSelf = self;
	BOOL allowWrite = info.requestWriteAccess;
	BOOL allowPhone = info.requestPhoneNumberAccess;
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_AuthConfirmation_LogIn()
				  message:message
		cancelButtonTitle:TGStr_Common_Cancel()
			okButtonTitle:TGStr_AuthConfirmation_LogIn()
		  completionBlock:^(bool okButtonPressed) {
			  TGChatViewController *strongSelf = weakSelf;
			  if (!strongSelf)
				  return;
			  if (!okButtonPressed) {
				  [strongSelf declineOauthRequestForUrl:url];
				  return;
			  }
			  [TGWebLinkService acceptOauthRequestWithUrl:url
												matchCode:matchCode
										 allowWriteAccess:allowWrite
								   allowPhoneNumberAccess:allowPhone
									tonConnectConnectData:nil
											   completion:^(TDHttpUrl *result, TDError *error) {
												   TGChatViewController *innerSelf = weakSelf;
												   if (!innerSelf)
													   return;
												   if (error) {
													   [innerSelf showAlertTitle:TGStr_AuthConfirmation_LoginFail_Title()
																		 message:TGFriendlyErrorText(error.message, TGStr_AuthConfirmation_LoginFail_TextUnknown())];
													   return;
												   }
												   if (result.url.length)
													   [TGWebViewController openURLString:result.url fromViewController:innerSelf];
												   else
													   [innerSelf showAlertTitle:TGStr_AuthConfirmation_LoginSuccess_Title() message:TGStr_AuthConfirmation_LoginSuccess_Text(domain)];
											   }];
		  }];
	[alert show];
}

@end
