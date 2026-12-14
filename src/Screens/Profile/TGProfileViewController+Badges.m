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

@implementation TGProfileViewController (Badges)

- (void)applyEmojiStatus:(TDEmojiStatus *)status sticker:(TDSticker *)sticker {
	if (!status) {
		self.emojiStatusShown = NO;
		self.headerBadgeGlyph = nil;
		self.headerBadgeToneName = nil;
		self.headerBadgeImageValue = nil;
		self.headerBadgeAnimationValue = nil;
		[self refreshScreen];
		return;
	}
	self.emojiStatusShown = YES;
	BOOL isTgs = TGStickerIsAnimated(sticker);
	int64_t badgeId = isTgs ? TGStickerFileId(sticker) : 0;
	if (!badgeId)
		badgeId = TGStickerPreviewFileId(sticker);
	BOOL sameBadge = badgeId > 0 && self.badgeFileId == badgeId;
	if (!sameBadge) {
		self.headerBadgeImageValue = nil;
		self.headerBadgeAnimationValue = nil;
	}
	NSString *emoji = sticker.emoji;
	NSString *glyph = emoji ?: @"⭐";
	self.headerBadgeGlyph = (TGProfileCanRenderText(glyph) || TGEmojiTextNeedsSubstitution(glyph)) ? glyph : nil;
	self.headerBadgeToneName = nil;
	[self refreshScreen];
	NSString *statusValue = [self statusRowValueFor:status emoji:self.headerBadgeGlyph];
	self.emojiStatusDetail = statusValue.length ? statusValue : nil;
	[self setDetail:statusValue forLabel:@"status"];

	if (badgeId <= 0) {
		self.badgeFileId = 0;
		self.headerBadgeImageValue = nil;
		self.headerBadgeAnimationValue = nil;
		[self refreshScreen];
		return;
	}
	if (sameBadge)
		return;
	self.badgeFileId = badgeId;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:badgeId completion:^(NSString *path) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!path.length || !strongSelf || strongSelf.badgeFileId != badgeId)
			return;
		if (isTgs) {
			TGLottieView *lottie = [[TGLottieView alloc] initWithFrame:CGRectMake(0, 0, 18, 18)];
			if ([lottie loadTGSFile:path]) {
				[lottie play];
				strongSelf.headerBadgeAnimationValue = lottie;
				strongSelf.headerBadgeGlyph = nil;
				[strongSelf refreshScreen];
			}
			return;
		}
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			UIImage *image = TGDecodeSquareThumbnail(path, 18.0f);
			if (!image)
				return;
			dispatch_async(dispatch_get_main_queue(), ^{
				if (weakSelf.badgeFileId != badgeId)
					return;
				weakSelf.headerBadgeImageValue = image;
				weakSelf.headerBadgeGlyph = nil;
				[weakSelf refreshScreen];
			});
		});
	}];
}

- (void)applyBotVerification:(TDBotVerification *)verification sticker:(TDSticker *)sticker {
	if (!verification || self.emojiStatusShown)
		return;
	int64_t badgeId = TGStickerPreviewFileId(sticker);
	BOOL sameBadge = badgeId > 0 && self.badgeFileId == badgeId;
	if (!sameBadge) {
		self.headerBadgeImageValue = nil;
		self.headerBadgeAnimationValue = nil;
	}
	NSString *emoji = sticker.emoji;
	NSString *glyph = emoji ?: @"✔";
	self.headerBadgeGlyph = (TGProfileCanRenderText(glyph) || TGEmojiTextNeedsSubstitution(glyph)) ? glyph : nil;
	self.headerBadgeToneName = nil;
	[self refreshScreen];

	NSString *botName = [TGContactsService nameForUserId:verification.botUserId];
	NSString *description = verification.customDescription.text;
	NSString *value = botName.length
		? TGStr_Profile_VerifiedByBot(botName)
		: TGStr_Profile_VerifiedByABot();
	if (description.length)
		value = [NSString stringWithFormat:@"%@ - %@", value, description];
	self.botVerificationDetail = value;
	[self setDetail:value forLabel:@"verified by"];

	if (badgeId <= 0) {
		self.badgeFileId = 0;
		self.headerBadgeImageValue = nil;
		self.headerBadgeAnimationValue = nil;
		[self refreshScreen];
		return;
	}
	if (sameBadge)
		return;
	self.badgeFileId = badgeId;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:badgeId completion:^(NSString *path) {
		if (!path.length || weakSelf.badgeFileId != badgeId)
			return;
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			UIImage *image = TGDecodeSquareThumbnail(path, 18.0f);
			if (!image)
				return;
			dispatch_async(dispatch_get_main_queue(), ^{
				if (weakSelf.badgeFileId != badgeId)
					return;
				weakSelf.headerBadgeImageValue = image;
				weakSelf.headerBadgeGlyph = nil;
				[weakSelf refreshScreen];
			});
		});
	}];
}

- (void)reloadEmojiStatus {
	__weak typeof(self) weakSelf = self;
	[TGContactsService emojiStatusForUser:self.userId completion:^(TDEmojiStatus *status, TDSticker *sticker, TDError *error) {
		if (error != nil)
			return;
		[weakSelf applyEmojiStatus:status sticker:sticker];
		if (!status) {
			[TGContactsService botVerificationForUser:weakSelf.userId completion:^(TDBotVerification *verification, TDSticker *verificationSticker, TDError *verificationError) {
				[weakSelf applyBotVerification:verification sticker:verificationSticker];
			}];
		}
	}];
}

- (void)reloadChatEmojiStatus {
	__weak typeof(self) weakSelf = self;
	[TGContactsService emojiStatusForChat:self.chatId completion:^(TDEmojiStatus *status, TDSticker *sticker, TDError *error) {
		if (error != nil)
			return;
		[weakSelf applyEmojiStatus:status sticker:sticker];
		if (!status) {
			[TGContactsService botVerificationForChat:weakSelf.chatId completion:^(TDBotVerification *verification, TDSticker *verificationSticker, TDError *verificationError) {
				[weakSelf applyBotVerification:verification sticker:verificationSticker];
			}];
		}
	}];
}

- (void)refreshAccountBadges {
	__weak typeof(self) weakSelf = self;
	if (self.userId) {
		[TGContactsService badgesForUser:self.userId completion:^(TGPeerBadges *badges) {
			[weakSelf applyAccountBadges:badges];
		}];
		return;
	}
	if (!self.chatId)
		return;
	[TGContactsService badgesForChat:self.chatId completion:^(TGPeerBadges *badges) {
		[weakSelf applyAccountBadges:badges];
	}];
}

- (void)applyAccountBadges:(TGPeerBadges *)badges {
	if (!badges || self.emojiStatusShown)
		return;
	NSString *mark = nil;
	NSString *tone = @"normal";
	if (badges.isScam) {
		mark = TGStr_Message_ScamAccount().uppercaseString;
		tone = @"danger";
	} else if (badges.isFake) {
		mark = TGStr_Message_FakeAccount().uppercaseString;
		tone = @"danger";
	} else if (badges.isVerified) {
		mark = @"✓";
		tone = @"accent";
	}
	if (!mark)
		return;
	self.headerBadgeGlyph = mark;
	self.headerBadgeToneName = tone;
	self.headerBadgeImageValue = nil;
	self.headerBadgeAnimationValue = nil;
	[self refreshScreen];
}

@end
