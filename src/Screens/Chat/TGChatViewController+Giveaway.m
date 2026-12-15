#import "TGChatViewController.h"
#import "TGFailedMessageTitle.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGChatViewControllerInternal.h"
#import "TGLinkPreviewPresentation.h"
#import "TGClient.h"
#import "TGMessageService.h"
#import "UIImage+WebP.h"
#import "TGLazyFramework.h"
#import "TGLottieView.h"
#import "TGMessageService.h"
#import "TGClient+Messages.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Premium.h"
#import "TGPremiumService.h"
#import "TGPremiumDerivation.h"
#import "TGDateUtils.h"
#import "TGContactsService.h"
#import "TGProfileViewController.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
#import "TGClient+Notifications.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGFlattenContext.h"
#import "TGFileDownloadService.h"
#import "TGUserDisplayNameStore.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGMessageRowCell.h"
#import "TGChatMessageLayout.h"
#import "TGImageDecode.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGMosaicLayout.h"
#import "TGCallViewController.h"
#import "TGActionSheet.h"
#import "TGMediaFullscreenController.h"
#import "TGMusicPlayer.h"
#import "TGStarsViewController.h"
#import "TGPremiumViewController.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGTheme.h"
#import <MobileCoreServices/MobileCoreServices.h>
#import "TGChatService.h"

@implementation TGChatViewController (Giveaway)

static NSString *TGChatGiveawayShortDate(NSTimeInterval seconds) {
	if (seconds <= 0)
		return @"";
	return [TGDateUtils stringForFullDate:(int)seconds];
}

static NSString *TGChatGiveawayOngoingStatusText(int64_t chatId, TDGiveawayInfoOngoing *running) {
	TDGiveawayParticipantStatus *status = running.status;
	NSString *channelTitle = [TGChatService titleForChatId:chatId];
	int32_t joinedChatDate = 0;
	int64_t adminChatId = 0;
	if ([status isKindOfClass:[TDGiveawayParticipantStatusAlreadyWasMember class]])
		joinedChatDate = ((TDGiveawayParticipantStatusAlreadyWasMember *)status).joinedChatDate;
	else if ([status isKindOfClass:[TDGiveawayParticipantStatusAdministrator class]])
		adminChatId = ((TDGiveawayParticipantStatusAdministrator *)status).chatId;
	NSString *statusText = nil;
	switch (status.kind) {
		case TDGiveawayParticipantStatusKindGiveawayParticipantStatusAlreadyWasMember:
			statusText = TGStr_Chat_Giveaway_Info_NotAllowedJoinedEarly(TGChatGiveawayShortDate(joinedChatDate));
			break;
		case TDGiveawayParticipantStatusKindGiveawayParticipantStatusAdministrator: {
			NSString *adminChatTitle = adminChatId ? [TGChatService titleForChatId:adminChatId] : channelTitle;
			if (!adminChatTitle.length)
				return nil;
			statusText = TGStr_Chat_Giveaway_Info_NotAllowedAdmin(adminChatTitle);
			break;
		}
		case TDGiveawayParticipantStatusKindGiveawayParticipantStatusDisallowedCountry:
			statusText = TGStr_Chat_Giveaway_Info_NotAllowedCountry();
			break;
		case TDGiveawayParticipantStatusKindGiveawayParticipantStatusEligible:
		case TDGiveawayParticipantStatusKindGiveawayParticipantStatusParticipating:
		case TDGiveawayParticipantStatusKindUnknown:
			if (!channelTitle.length)
				return nil;
			statusText = TGStr_Chat_Giveaway_Info_Participating(channelTitle);
			break;
	}
	if (running.isEnded)
		statusText = [statusText stringByAppendingFormat:@" %@", TGStr_Chat_Giveaway_Info_AlmostOver()];
	return statusText;
}

static NSString *TGChatGiveawayCompletedStatusText(TDGiveawayInfoCompleted *finished) {
	BOOL winner = finished.isWinner;
	BOOL refunded = finished.wasRefunded;
	NSString *giftCode = finished.giftCode;
	long long wonStars = finished.wonStarCount;
	NSString *statusText = TGStr_Chat_Giveaway_Info_DidntWin();
	if (refunded) {
		statusText = TGStr_Chat_Giveaway_Info_Refunded();
	} else if (winner && giftCode.length) {
		statusText = TGStr_Chat_Giveaway_Info_Won(TGStr_Chat_Giveaway_Info_ViewPrize());
	} else if (winner && wonStars > 0) {
		NSString *starsWord = TGStr_Chat_Giveaway_Info_Stars_Stars((NSInteger)wonStars);
		statusText = TGStr_Chat_Giveaway_Info_Won(starsWord);
	} else if (winner) {
		statusText = [TGStr_Chat_Giveaway_Info_Won(@"")
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	}
	return statusText;
}

static NSString *TGChatGiveawayStatusText(int64_t chatId, TDGiveawayInfo *info) {
	if ([info isKindOfClass:[TDGiveawayInfoOngoing class]])
		return TGChatGiveawayOngoingStatusText(chatId, (TDGiveawayInfoOngoing *)info);
	if ([info isKindOfClass:[TDGiveawayInfoCompleted class]])
		return TGChatGiveawayCompletedStatusText((TDGiveawayInfoCompleted *)info);
	return nil;
}

- (void)showGiveawayStatusForMessage:(TGMessagePresentation *)m {
	int64_t messageId = m.message.identifier;
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGPremiumService giveawayInfoWithChatId:chatId messageId:messageId completion:^(TDGiveawayInfo *info, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[strongSelf showAlertTitle:(strongSelf.chatTitle.length ? strongSelf.chatTitle : TGStr_Message_Giveaway())
								message:TGFriendlyErrorText(error.message, TGStr_Premium_NoDetailsForThisGiveaway())];
			return;
		}
		NSString *status = TGChatGiveawayStatusText(chatId, info);
		[strongSelf showAlertTitle:(strongSelf.chatTitle.length ? strongSelf.chatTitle : TGStr_Message_Giveaway())
							message:(status.length ? status : TGStr_Premium_NoDetailsForThisGiveaway())];
	}];
}

@end
