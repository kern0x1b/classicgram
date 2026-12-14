#import "TDLib.h"
#import "TGGroupInfo.h"
#import "TGListBackground.h"
#import "TGBusinessOpenState.h"
#import "TGBusinessOpeningDay.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileButtonsCell.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsViewController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGSupergroupUsernamesViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfileService.h"
#import "TGContactsService.h"
#import "TGSecretChatService.h"
#import "TGFlattenContacts.h"
#import "TGFileDownloadService.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGDirectMessagesViewController.h"
#import "TGDirectMessagesSettingsViewController.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGGroupCallViewController.h"
#import "TGChatBackgroundViewController.h"
#import "TGChatThemeViewController.h"
#import "TGGroupMembersViewController.h"
#import "TGInviteLinksViewController.h"
#import "TGChatEventsViewController.h"
#import "TGChatViewController.h"
#import "TGContactsViewController.h"
#import "TGStoriesViewController.h"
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
#import "TGImageRender.h"
#import "TGProfileViewControllerDirectMessagesCategories.h"

@implementation TGProfileViewController (DirectMessages)

- (void)openOrToggleDirectMessagesGroup {
	TGDirectMessagesSettingsViewController *settings =
		[[TGDirectMessagesSettingsViewController alloc] init];
	settings.source.topicsChatId = self.directMessagesChatId;
	settings.source.chatTitle = self.groupTitle;
	settings.source.messagesEnabled = self.directMessagesGroup;
	settings.source.starCount = self.directMessagesStarCount;

	__weak typeof(self) weakSelf = self;
	settings.source.onChange = ^(BOOL enabled, NSInteger starCount, void (^completion)(BOOL ok)) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf) {
			if (completion)
				completion(NO);
			return;
		}
		[strongSelf setDirectMessagesGroupEnabled:enabled starCount:starCount completion:completion];
	};
	settings.source.onOpenTopics = ^{
		TGProfileViewController *strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf pushDirectMessagesTopics];
	};

	[self.navigationController pushViewController:settings animated:YES];
}

- (void)pushDirectMessagesTopics {
	if (!self.directMessagesChatId)
		return;
	TGDirectMessagesViewController *topics = [[TGDirectMessagesViewController alloc] init];
	topics.chatId = self.directMessagesChatId;
	topics.chatTitle = self.groupTitle;
	[self.navigationController pushViewController:topics animated:YES];
}

- (void)setDirectMessagesGroupEnabled:(BOOL)enabled
							 starCount:(NSInteger)starCount
							completion:(void (^)(BOOL ok))completion {
	__weak typeof(self) weakSelf = self;
	[TGProfileService setChat:self.chatId directMessagesGroupEnabled:enabled starCount:starCount completion:^(BOOL ok) {
		TGProfileViewController *strongSelf = weakSelf;
		if (strongSelf && ok) {
			strongSelf.directMessagesGroup = enabled;
			strongSelf.directMessagesStarCountKnown = YES;
			strongSelf.directMessagesStarCount = starCount;
			[strongSelf loadManagement];
		}
		if (completion)
			completion(ok);
	}];
}

@end
