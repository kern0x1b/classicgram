#import "TDError.h"
#import "TDLib.h"
#import "TGChatManagementService.h"
#import "TGProfileViewController.h"
#import "TGFriendlyError.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileButtonsCell.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGSimilarChannelsController.h"
#import "TGSimilarChannelsScreenBridge.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfileService.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGSettingsService.h"
#import "TGChatService.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGColourViewController.h"
#import "TGEmojiStatusPickerViewController.h"
#import "TGChatViewController.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TDLib.h"
#import "TGChatManagementDerivation.h"
#import "TGGroupInfo.h"
#import "TGPremiumService.h"
#import "TGProfileViewController+ManagementToggles.h"

@implementation TGProfileViewController (ManagementToggles)

- (void)toggleSignatures:(BOOL)authorsRow {
	BOOL sign = self.signMessages;
	BOOL authors = self.showAuthorProfiles;
	if (authorsRow)
		authors = !authors;
	else
		sign = !sign;
	__weak typeof(self) weakSelf = self;
	[TGProfileService setChannelSignaturesForChat:self.chatId signMessages:sign showAuthorProfiles:authors completion:^(TDError *error) {
		if (!error) {
			weakSelf.signMessages = sign;
			weakSelf.showAuthorProfiles = authors;
			[weakSelf rebuildManageRows];
		}
		[weakSelf showToast:(!error ? TGStr_Toast_SignaturesUpdated() : TGStr_Toast_CouldNotChangeSignatures())];
	}];
}

- (void)setHistoryAvailableTo:(BOOL)available {
	if (available == self.historyAvailable)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService setChat:self.chatId allHistoryAvailable:available changed:^{
		weakSelf.historyAvailable = available;
		[weakSelf rebuildManageRows];
	} actual:^(BOOL actual, TDError *error) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf || error || actual == strongSelf.historyAvailable)
			return;
		strongSelf.historyAvailable = actual;
		[strongSelf rebuildManageRows];
	} finished:^(TDError *error) {
		NSString *changed = available ? TGStr_Toast_HistoryVisibleToNewMembers() : TGStr_Toast_HistoryHiddenFromNewMembers();
		[weakSelf showToast:(!error ? changed : TGStr_Toast_CouldNotChangeHistorySetting())];
	}];
}

- (void)toggleHiddenMembers {
	BOOL hidden = !self.hiddenMembers;
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService setChat:self.chatId hiddenMembers:hidden
				   completion:^(TDError *error) {
					   if (!error) {
						   weakSelf.hiddenMembers = hidden;
						   [weakSelf rebuildManageRows];
					   }
					   NSString *changed = hidden ? TGStr_Toast_MemberListHidden() : TGStr_Toast_MemberListVisible();
					   [weakSelf showToast:(!error ? changed : TGStr_Toast_CouldNotChangeMemberList())];
				   }];
}

- (void)toggleAntiSpam {
	BOOL enabled = !self.antiSpam;
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService setChat:self.chatId antiSpamEnabled:enabled
				   completion:^(TDError *error) {
					   if (!error) {
						   weakSelf.antiSpam = enabled;
						   [weakSelf rebuildManageRows];
					   }
					   [weakSelf showToast:(!error ? (enabled ? TGStr_Toast_AntiSpamOn() : TGStr_Toast_AntiSpamOff())
											   : TGStr_Toast_CouldNotChangeAntiSpam())];
				   }];
}

- (void)toggleProtectedContent {
	BOOL restricted = !self.protectedContent;
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService setChat:self.chatId protectedContent:restricted
				   completion:^(TDError *error) {
					   if (!error) {
						   weakSelf.protectedContent = restricted;
						   [weakSelf rebuildManageRows];
					   }
					   NSString *changed = restricted ? TGStr_Toast_SavingContentRestricted() : TGStr_Toast_SavingContentAllowed();
					   [weakSelf showToast:(!error ? changed : TGStr_Toast_CouldNotChangeContentProtection())];
				   }];
}

- (void)toggleAutomaticTranslation {
	BOOL enabled = !self.automaticTranslation;
	__weak typeof(self) weakSelf = self;
	[TGProfileService setGroup:self.chatId hasAutomaticTranslation:enabled
					 completion:^(TDError *error) {
						 if (!error) {
							 weakSelf.automaticTranslation = enabled;
							 [weakSelf rebuildManageRows];
						 }
						 NSString *changed = enabled ? TGStr_Toast_AutoTranslationOn() : TGStr_Toast_AutoTranslationOff();
						 [weakSelf showToast:(!error ? changed : TGStr_Toast_CouldNotChangeAutoTranslation())];
					 }];
}

@end
