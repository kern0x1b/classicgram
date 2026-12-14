#import "TGProfileViewControllerInternal.h"
#import "TGProfileListBridge.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGListBackground.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGStickerDerivation.h"
#import "TGUserStatusDerivation.h"
#import "TGContactsService.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGProfileDetailItem.h"
#import "TGProfileDetailItemBuilder.h"
#import "TGProfileDetailRowData.h"
#import "TGProfileDetailRowHeight.h"
#import "TGProfileButtonsRowData.h"
#import "TGProfileSectionMetrics.h"
#import "TGProfileStyle.h"
#import "TGTableScreen.h"
#import "TGUserDisplayNameStore.h"
#import "TGProfileService.h"
#import "TGStoryService.h"
#import "TGContactsService.h"
#import "TGFlattenContacts.h"
#import "TGFileDownloadService.h"
#import "TGSettingsService.h"
#import "TGChatService.h"
#import "TGTheme.h"
#import "TGLottieView.h"
#import "TGIcons.h"
#import "TGCallViewController.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGChatViewController.h"
#import "TGLazyFramework.h"
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGHexColour.h"
#import "TDAudio.h"
#import "TDFile.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGProfileViewControllerListCategories.h"

@implementation TGProfileViewController (Header)

- (NSString *)headerTitle {
	return TGProfileText(self.name) ?: @"";
}

- (NSString *)headerStatus {
	return self.headerStatusText ?: @"";
}

- (long long)headerStatusDate {
	return self.statusInfo.wasOnline;
}

- (NSString *)headerBadge {
	return self.headerBadgeGlyph ?: @"";
}

- (NSString *)headerBadgeTone {
	return self.headerBadgeToneName ?: @"normal";
}

- (id)headerBadgeImage {
	return self.headerBadgeImageValue;
}

- (id)headerBadgeAnimation {
	return self.headerBadgeAnimationValue;
}

- (BOOL)headerVariantIsGroup {
	return [self isGroupProfile];
}

- (long long)headerUserId {
	return self.userId;
}

- (long long)headerChatId {
	return self.chatId;
}

- (BOOL)headerIsChat {
	return self.userId == 0 && self.chatId != 0;
}

- (NSInteger)headerHeight {
	return [self isGroupProfile] ? (NSInteger)kGroupTitleContainerHeight : (NSInteger)kTitleContainerHeight;
}

- (void)refreshStatus {
	__weak typeof(self) weakSelf = self;
	if (self.userId) {
		[TGContactsService statusInfoForUser:self.userId completion:^(TGUserPresence *info) {
			NSString *text = TGProfileText(info.text);
			if (info)
				weakSelf.statusInfo = info;
			long long wasOnline = info.wasOnline;
			NSString *dated = TGProfileLastSeenText(wasOnline);
			if (dated)
				text = dated;
			if (text) {
				weakSelf.headerStatusText = text;
				[weakSelf refreshScreen];
				return;
			}
			[TGSettingsService statusForUser:weakSelf.userId completion:^(NSString *status, TDError *error) {
				weakSelf.headerStatusText = error ? @"" : TGProfileText(status);
				[weakSelf refreshScreen];
			}];
		}];
		return;
	}
	if (!self.chatId)
		return;
	[TGContactsService groupOnlineSummaryForChat:self.chatId completion:^(NSString *text, NSInteger members, NSInteger online) {
		if (members > 0 && members != weakSelf.memberCount) {
			weakSelf.memberCount = members;
			[weakSelf rebuildManageRows];
		}
		NSString *summary = TGProfileText(text);
		if (summary) {
			weakSelf.headerStatusText = summary;
			[weakSelf refreshScreen];
			return;
		}
		[TGProfileService memberCountForChat:weakSelf.chatId completion:^(NSInteger count) {
			if (count > 0) {
				weakSelf.headerStatusText = TGStr_Conversation_StatusMembers(count);
				[weakSelf refreshScreen];
			}
		}];
	}];
}

- (void)statusPressed {
	NSString *hint = [self.statusInfo hiddenHint];
	if (!hint.length)
		return;
	[[[TGAlertView alloc] initWithTitle:nil message:hint delegate:nil
					  cancelButtonTitle:TGStr_Common_OK()
					  otherButtonTitles:nil] show];
}

- (void)avatarPressed {
	if (!self.userId || self.profilePhotosLoaded)
		return;
	self.profilePhotosLoaded = YES;
	__weak typeof(self) weakSelf = self;
	[TGContactsService profilePhotosForUser:self.userId offset:0 limit:kOverlayPhotoLimit
								 completion:^(NSArray *photos, NSInteger total, TDError *error) {
									 [weakSelf adoptProfilePhotos:photos];
								 }];
}

@end
