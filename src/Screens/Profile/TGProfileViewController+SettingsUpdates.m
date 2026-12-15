#import "TDLib.h"
#import "TGChatManagementService.h"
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
#import "TGProfileViewController+SettingsUpdates.h"

@implementation TGProfileViewController (SettingsUpdates)

- (void)applyUnrestrictBoostPresetAtIndex:(NSInteger)index {
	if (index < 0)
		return;
	NSInteger count = index;
	__weak typeof(self) weakSelf = self;
	[TGProfileService setGroup:self.chatId unrestrictBoostCount:count
					completion:^(TDError *error) {
						if (!error) {
							weakSelf.unrestrictBoostCount = count;
							[weakSelf rebuildManageRows];
						}
						[weakSelf showToast:(!error ? TGStr_Toast_BoostBypassUpdated()
												: TGStr_Toast_CouldNotChangeBoostBypass())];
					}];
}

- (void)applyChannelMainProfileTabAtIndex:(NSInteger)index {
	if (index != 0 && index != 1)
		return;
	TDProfileTabKind tab = index == 1 ? TDProfileTabKindProfileTabGifts : TDProfileTabKindProfileTabPosts;
	TDProfileTabKind previous = self.channelMainProfileTab;
	self.channelMainProfileTab = tab;
	[self rebuildManageRows];
	__weak typeof(self) weakSelf = self;
	[TGProfileService setGroup:self.chatId mainProfileTab:tab completion:^(TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			strongSelf.channelMainProfileTab = previous;
			[strongSelf rebuildManageRows];
			[strongSelf showToast:TGStr_Toast_CouldNotChangeProfileTab()];
			return;
		}
		[strongSelf showToast:TGStr_PeerInfo_Tabs_SetMainTab_Succeed()];
	}];
}

- (void)upgradeToSupergroup {
	__weak typeof(self) weakSelf = self;
	[TGProfileService upgradeBasicGroupToSupergroup:self.chatId
										 completion:^(int64_t newChatId, TDError *error) {
											 if (error) {
												 [weakSelf showToast:TGStr_Login_UnknownError()];
												 return;
											 }
											 [weakSelf applyUpgradedChatId:newChatId];
											 [weakSelf showToast:TGStr_Toast_GroupUpgraded()];
										 }];
}

- (void)applyUpgradedChatId:(int64_t)newChatId {
	if (!newChatId)
		return;
	self.chatId = newChatId;
	self.managementLoaded = NO;
	self.manageFlagsKnown = NO;
	self.manageRows = @[];
	[self refreshScreen];
	[self loadDetails];
	[self refreshStatus];
	if (self.onChatUpgraded)
		self.onChatUpgraded(newChatId);
}

- (void)convertToBroadcastGroup {
	__weak typeof(self) weakSelf = self;
	[TGProfileService convertGroupToBroadcastGroup:self.chatId completion:^(TDError *error) {
		if (!error)
			[weakSelf loadManagement];
		[weakSelf showToast:(!error ? TGStr_Toast_ConvertedToBroadcastGroup()
								: TGStr_Toast_CouldNotConvertGroup())];
	}];
}

- (void)setStickerSetNamed:(NSString *)name {
	__weak typeof(self) weakSelf = self;
	[TGProfileService setGroup:self.chatId
				stickerSetName:(name.length ? name : nil)
		completion:^(TDError *error) {
			if (!error) {
				[weakSelf showToast:(name.length ? TGStr_Toast_GroupStickersSet()
												 : TGStr_Toast_GroupStickersRemoved())];
				return;
			}
			[weakSelf showToast:TGStr_Channel_Stickers_NotFound()];
		}];
}

- (void)saveChatDescription:(NSString *)description {
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService setDescription:(description ?: @"") forChat:self.chatId completion:^(TDError *error) {
		if (!error) {
			weakSelf.chatDescription = description.length ? description : nil;
			if (description.length) {
				[weakSelf setDetail:description forLabel:@"about"];
			} else {
				NSMutableArray *kept = [NSMutableArray array];
				for (NSArray *pair in weakSelf.details) {
					if (pair.count > 0 && [pair[0] isEqualToString:@"about"])
						continue;
					[kept addObject:pair];
				}
				weakSelf.details = kept;
				[weakSelf refreshScreen];
			}
			[weakSelf rebuildManageRows];
		}
		[weakSelf showToast:(!error ? TGStr_Toast_DescriptionSaved()
								: TGStr_Toast_CouldNotSaveDescription())];
	}];
}

@end
