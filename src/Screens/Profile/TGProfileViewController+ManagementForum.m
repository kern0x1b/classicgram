#import "TDError.h"
#import "TDLib.h"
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
#import "TGLazyFramework.h"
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
#import "TGProfileViewController+ManagementForum.h"

@implementation TGProfileViewController (ManagementForum)

- (void)loadViewAsTopics {
	if (!self.chatId || !self.forumChat || !self.chatOwner)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService viewAsTopicsForChat:self.chatId completion:^(BOOL viewAsTopics, TDError *error) {
		if (error)
			return;
		weakSelf.viewAsTopics = viewAsTopics;
		weakSelf.viewAsTopicsKnown = YES;
		[weakSelf rebuildManageRows];
	}];
}

- (void)applyViewAsTopics:(BOOL)viewAsTopics {
	__weak typeof(self) weakSelf = self;
	[TGProfileService setViewAsTopics:viewAsTopics forChat:self.chatId completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error)
			[strongSelf showToast:TGStr_Toast_ViewAsTopicsFailed()];
		else
			strongSelf.viewAsTopics = viewAsTopics;
		[strongSelf rebuildManageRows];
	}];
}

- (void)loadForumTopicCount {
	if (!self.chatId || !self.forumChat)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService forumTopicRowsForChat:self.chatId completion:^(NSArray *topics, TDError *error) {
		if (error)
			return;
		weakSelf.forumTopicsKnown = YES;
		weakSelf.forumTopicCount = (NSInteger)topics.count;
		[weakSelf rebuildManageRows];
	}];
}

- (void)setForumMode:(BOOL)isForum {
	if (!self.chatId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService setForumMode:isForum forChat:self.chatId lookupFailed:^(TDError *error) {
		[weakSelf showToast:TGStr_Login_UnknownError()];
	} notSupergroup:^{
		[weakSelf showToast:TGStr_Toast_OnlyOwnerCanChangeTopics()];
	} changed:^{
		weakSelf.forumChat = isForum;
		weakSelf.forumTopicsKnown = NO;
		weakSelf.forumTopicCount = 0;
		[weakSelf rebuildManageRows];
	} topicRows:^(NSArray *topics, TDError *error) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		strongSelf.forumTopicsKnown = YES;
		strongSelf.forumTopicCount = (NSInteger)topics.count;
		[strongSelf rebuildManageRows];
	} finished:^(TDError *error) {
		NSString *changed = isForum ? TGStr_Toast_TopicsTurnedOn() : TGStr_Toast_TopicsTurnedOff();
		[weakSelf showToast:(error ? TGStr_Toast_OnlyOwnerCanChangeTopics() : changed)];
	}];
}

@end
