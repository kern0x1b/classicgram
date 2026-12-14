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

@implementation TGChatViewController (MediaTimestamps)

- (NSTimeInterval)mediaTimestampInMessage:(TGMessagePresentation *)m {
	NSString *text = [self textOf:m];
	if (!text.length)
		return -1;

	NSScanner *scanner = [NSScanner scannerWithString:text];
	NSCharacterSet *digits = [NSCharacterSet decimalDigitCharacterSet];
	while (![scanner isAtEnd]) {
		[scanner scanUpToCharactersFromSet:digits intoString:NULL];
		NSInteger first = 0;
		NSInteger mark = scanner.scanLocation;
		if (![scanner scanInteger:&first])
			break;
		if (scanner.scanLocation >= text.length ||
			[text characterAtIndex:scanner.scanLocation] != ':') {
			if (scanner.scanLocation == mark)
				scanner.scanLocation = mark + 1;
			continue;
		}
		scanner.scanLocation += 1;
		NSInteger second = 0;
		if (![scanner scanInteger:&second])
			continue;
		if (scanner.scanLocation < text.length &&
			[text characterAtIndex:scanner.scanLocation] == ':') {
			scanner.scanLocation += 1;
			NSInteger third = 0;
			if ([scanner scanInteger:&third])
				return first * 3600 + second * 60 + third;
			continue;
		}
		return first * 60 + second;
	}
	return -1;
}

- (BOOL)openMediaTimestamp:(NSTimeInterval)seconds forRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	TGMessagePresentation *target = nil;

	NSNumber *replyTo = m.replyId;
	int64_t replyChatId = m.replyChatId;
	if (replyTo && (!replyChatId || replyChatId == self.chatId)) {
		for (TGMessagePresentation *candidate in self.messages)
			if ([candidate.messageId isEqual:replyTo])
				target = candidate;
	}
	if (!target)
		return NO;

	NSString *kind = target.kind;
	if (![@"messageVoiceNote" isEqualToString:kind] &&
		![@"messageAudio" isEqualToString:kind])
		return NO;

	[self playAudioMessage:target fromSeconds:seconds];
	return YES;
}

@end
