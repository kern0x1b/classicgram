#import "TGSnackbar.h"
#import "TGAccountDerivation.h"
#import "TGImageStaging.h"
#import "TDLib.h"
#import "TGGroupedCaption.h"
#import "TGListBackground.h"
#import "TGActionSheet.h"
#import "TGSettingValueText.h"
#import "TGFriendlyError.h"
#import "TGAccountSettingsViewController.h"
#import "TGAccountSettingsContent.h"
#import "TGAccountUsernamesViewController.h"
#import "TGImageDecode.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGNotificationCatalog.h"
#import "TGNotificationManager.h"
#import "TGEmoji.h"
#import "RootViewController.h"
#import "TGTheme.h"
#import "TGDeviceViewController.h"
#import "TGWebBrowserSettingsViewController.h"
#import "TGDevice.h"
#import "TGQRCodeViewController.h"
#import "TGProxyViewController.h"
#import "TGPrivacyViewController.h"
#import "TGColourViewController.h"
#import "TGEmojiStatusPickerViewController.h"
#import "TGPremiumViewController.h"
#import "TGClient+Premium.h"
#import "TGProfileAudioViewController.h"
#import "TGPrivacyViewController.h"
#import "TGTabBar.h"
#import "TGClient+ChatList.h"
#import "TGClient+Account.h"
#import "TGUserStatusDerivation.h"
#import "TGClient+Notifications.h"
#import "TGClient+Contacts.h"
#import "TGAccountInfoService.h"
#import "TGChatService.h"
#import "TGContactsService.h"
#import "TGSettingsService.h"
#import "TGCapabilities.h"
#import "TGAccountManager.h"
#import "TGPhoneFormat.h"
#import "TGIcons.h"
#import <QuartzCore/QuartzCore.h>
#import "UIView+SafeTint.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGResendCountdown.h"
#import "TGImageRender.h"
#import "TGAccountSettingsViewControllerInternal.h"

@implementation TGAccountSettingsViewController (Loading)

- (void)reload {
	[self reloadAccountInfo];
	[self reloadProfileFields];
	[self reloadUsernames];
	[self reloadPublicLink];
	[self reloadPhotos];
	[self reloadColour];
	[self reloadEmojiStatus];
}

- (void)reloadColour {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService myAccentColorsWithCompletion:^(TDUser *me) {
		typeof(self) strongSelf = weakSelf;
		if (!me || !strongSelf)
			return;
		NSInteger colorId = me.accentColorId;
		NSInteger safeColorId = colorId < 0 ? 0 : colorId % 7;
		NSString *colourName = nil;
		switch (safeColorId) {
			case 0: colourName = TGStr_Misc_ColourNameRed(); break;
			case 1: colourName = TGStr_Misc_ColourNameOrange(); break;
			case 2: colourName = TGStr_Misc_ColourNameViolet(); break;
			case 3: colourName = TGStr_Misc_ColourNameGreen(); break;
			case 4: colourName = TGStr_Misc_ColourNameCyan(); break;
			case 5: colourName = TGStr_Misc_ColourNameBlue(); break;
			default: colourName = TGStr_Misc_ColourNamePink(); break;
		}
		strongSelf.colourDetail = colourName;
		[strongSelf refreshScreen];
	}];
}

- (void)reloadEmojiStatus {
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService emojiStatusStickerForCurrentUserWithCompletion:^(TDSticker *sticker, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.emojiStatusDetail = TGFriendlyErrorText(error.message, TGStr_Login_UnknownError());
			[strongSelf refreshScreen];
			return;
		}
		NSString *glyph = sticker.emoji;
		strongSelf.emojiStatusDetail = glyph.length ? glyph : TGStr_Stickers_SuggestNone();
		[strongSelf refreshScreen];
	}];
}

- (void)reloadAccountInfo {
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService accountWithPhoneDetailsWithCompletion:^(TDUser *user, TDPhoneNumberInfo *number, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (user)
			strongSelf.account = user;
		if (error) {
			strongSelf.phoneDetail = TGFriendlyErrorText(error.message, TGStr_Login_UnknownError());
			[strongSelf refreshScreen];
			return;
		}
		if (!number) {
			strongSelf.phoneDetail = nil;
		} else {
			NSString *formatted = number.formattedPhoneNumber;
			NSString *country = number.country.name;
			NSString *calling = number.countryCallingCode;
			NSString *dialled = calling.length
				? [NSString stringWithFormat:@"+%@ %@", calling, formatted]
				: [NSString stringWithFormat:@"+%@", formatted];
			strongSelf.phoneDetail = country.length
				? [NSString stringWithFormat:@"%@ (%@)", dialled, country]
				: dialled;
		}
		[strongSelf refreshScreen];
	}];
}

- (void)reloadProfileFields {
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService profileInfoWithPersonalChatTitleWithCompletion:^(TDUser *user, TDUserFullInfo *fullInfo) {
		if (!user)
			return;
		TDBirthdate *birthdate = fullInfo.birthdate;
		NSInteger day = birthdate.day;
		NSInteger month = birthdate.month;
		NSInteger year = birthdate.year;
		if (day > 0 && month > 0)
			weakSelf.birthdayValue = year > 0
				? [NSString stringWithFormat:@"%02ld.%02ld.%04ld",
					  (long)day, (long)month, (long)year]
				: [NSString stringWithFormat:@"%02ld.%02ld", (long)day, (long)month];
		else
			weakSelf.birthdayValue = nil;
		[weakSelf refreshScreen];

		int64_t personal = fullInfo.personalChatId;
		if (!personal) {
			weakSelf.personalChatTitle = nil;
			[weakSelf refreshScreen];
			return;
		}
	} titleCompletion:^(NSString *personalChatTitle) {
		weakSelf.personalChatTitle = [personalChatTitle isKindOfClass:[NSString class]]
			? personalChatTitle
			: nil;
		[weakSelf refreshScreen];
	}];
}

- (void)reloadUsernames {
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService usernamesWithCompletion:^(TDUsernames *usernames, TDError *error) {
		weakSelf.usernames = error ? nil : usernames;
		[weakSelf refreshScreen];
	}];
}

- (void)reloadPublicLink {
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService publicLinkWithCompletion:^(NSString *url, NSInteger expiresIn, TDError *error) {
		weakSelf.publicLink = [url isKindOfClass:[NSString class]] ? url : nil;
		weakSelf.publicLinkExpiry = expiresIn;
		[weakSelf refreshScreen];
	}];
}

- (void)reloadPhotos {
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService profilePhotosWithCompletion:^(TDChatPhotos *photos, TDError *error) {
		BOOL failed = error != nil;
		if (!failed)
			weakSelf.photos = photos.photos;
		weakSelf.photosLoaded = !failed;
		weakSelf.photosFailed = failed;
		[weakSelf refreshScreen];
	}];
}

@end
