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

typedef NS_ENUM(NSInteger, TGAccountCodeButton) {
	TGAccountCodeButtonConfirm,
	TGAccountCodeButtonResend,
	TGAccountCodeButtonRetry,
	TGAccountCodeButtonMissingCode,
};

@interface TGAccountSettingsViewController () <TGAccountSettingsBridge, UIActionSheetDelegate, UIAlertViewDelegate,
												 UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) TDUser *account;
@property (nonatomic, strong) NSString *phoneDetail;
@property (nonatomic, strong) TDUsernames *usernames;
@property (nonatomic, strong) NSString *publicLink;
@property (nonatomic, assign) NSInteger publicLinkExpiry;
@property (nonatomic, strong) NSArray<TDChatPhoto *> *photos;
@property (nonatomic, assign) BOOL photosLoaded;
@property (nonatomic, assign) BOOL photosFailed;
@property (nonatomic, strong) NSString *birthdayValue;
@property (nonatomic, strong) NSString *personalChatTitle;
@property (nonatomic, strong) NSString *colourDetail;
@property (nonatomic, strong) NSString *emojiStatusDetail;
@property (nonatomic, strong) NSArray *chatPicks;
@property (nonatomic, strong) UIPopoverController *pickerPopover;
@property (nonatomic, assign) BOOL pickingPublicPhoto;
@property (nonatomic, strong) UIActionSheet *birthdaySheet;
@property (nonatomic, strong) UIDatePicker *birthdayPicker;
@property (nonatomic, strong) UISwitch *birthdayHideYearSwitch;
@property (nonatomic, strong) id userProfileObserverToken;
@property (nonatomic, strong) TGResendCountdown *numberCodeResendCountdown;
@property (nonatomic, assign) NSInteger numberCodeResendSeconds;
@property (nonatomic, strong) NSString *numberCodeDescription;
@property (nonatomic, strong) NSString *numberCodeNextTitle;
@property (nonatomic, copy) NSArray *codeAlertButtonRoles;
@end

@implementation TGAccountSettingsViewController

- (instancetype)init {
	self = [super init];
	if (self)
		self.bridge = self;
	return self;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (TGAccountSettingsContent *)content {
	TGAccountSettingsContent *content = [[TGAccountSettingsContent alloc] init];
	content.nameText = [self nameText];
	content.phoneText = [self phoneText];
	content.usernameText = [self usernameText];
	content.publicLinkText = [self publicLinkText];
	content.photosText = [self photosText];
	content.birthdayText = [self birthdayText];
	content.personalChannelText = [self personalChannelText];
	content.colourText = [self colourText];
	content.emojiStatusText = [self emojiStatusText];
	return content;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];

	__weak typeof(self) weakSelf = self;
	self.userProfileObserverToken = [TGUserProfileDidChange observeOnMainQueue:^(TGUserProfileDidChangePayload *payload) {
		TGAccountSettingsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		int64_t myUserId = [[TGSettingsService me][@"id"] longLongValue];
		if (!myUserId || payload.userId != myUserId)
			return;
		[strongSelf reloadEmojiStatus];
	}];
}

- (void)dealloc {
	[_numberCodeResendCountdown stop];
	if (_userProfileObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_userProfileObserverToken];
}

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
	[TGAccountInfoService currentUserWithCompletion:^(TDUser *user, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.emojiStatusDetail = TGFriendlyErrorText(error.message, TGStr_Login_UnknownError());
			[strongSelf refreshScreen];
			return;
		}
		int64_t myUserId = user.identifier;
		[TGContactsService emojiStatusForUser:myUserId completion:^(TDEmojiStatus *status, TDSticker *sticker, TDError *statusError) {
			typeof(self) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (statusError != nil) {
				innerSelf.emojiStatusDetail = TGFriendlyErrorText(statusError.message, TGStr_Login_UnknownError());
				[innerSelf refreshScreen];
				return;
			}
			NSString *glyph = sticker.emoji;
			innerSelf.emojiStatusDetail = glyph.length ? glyph : TGStr_Stickers_SuggestNone();
			[innerSelf refreshScreen];
		}];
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
	[TGAccountInfoService profileInfoWithCompletion:^(TDUser *user, TDUserFullInfo *fullInfo, TDError *error) {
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
		[TGChatService titleForChatId:personal completion:^(NSString *title, TDError *error) {
			weakSelf.personalChatTitle = [title isKindOfClass:[NSString class]]
				? title
				: nil;
			[weakSelf refreshScreen];
		}];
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

- (NSString *)accountName {
	NSString *first = self.account.firstName;
	NSString *last = self.account.lastName;
	return last.length ? [NSString stringWithFormat:@"%@ %@", first, last] : first;
}

- (NSString *)nameText {
	NSString *name = [self accountName];
	return name.length ? name : @"...";
}

- (NSString *)phoneText {
	return self.phoneDetail.length ? self.phoneDetail : @"...";
}

- (NSString *)usernameText {
	if (!self.usernames)
		return @"...";
	NSString *editable = self.usernames.editableUsername;
	NSArray<NSString *> *active = self.usernames.activeUsernames;
	if (!editable.length && !active.count)
		return TGStr_Stickers_SuggestNone();
	NSString *head = editable.length ? [NSString stringWithFormat:@"@%@", editable]
									 : [NSString stringWithFormat:@"@%@", active[0]];
	if (active.count > 1)
		return [NSString stringWithFormat:@"%@ +%lu", head,
			(unsigned long)(active.count - 1)];
	return head;
}

- (NSString *)publicLinkText {
	if (!self.publicLink.length)
		return @"...";
	if (self.publicLinkExpiry > 0)
		return TGStr_InviteLink_ExpiresIn([NSString stringWithFormat:@"%ld min", (long)(self.publicLinkExpiry / 60)]);
	return self.publicLink;
}

- (NSString *)photosText {
	return TGSettingValueText(self.photosLoaded, self.photosFailed,
			[NSString stringWithFormat:@"%lu", (unsigned long)self.photos.count]);
}

- (NSString *)birthdayText {
	return self.birthdayValue.length ? self.birthdayValue : TGStr_AutoDownloadSettings_NotSet();
}

- (NSString *)personalChannelText {
	return self.personalChatTitle.length ? self.personalChatTitle : TGStr_Stickers_SuggestNone();
}

- (NSString *)colourText {
	return self.colourDetail.length ? self.colourDetail : @"...";
}

- (NSString *)emojiStatusText {
	return self.emojiStatusDetail.length ? self.emojiStatusDetail : @"...";
}

- (void)nameTapped {
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_EditProfile_Title()
				  message:nil
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_Done(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].text = [self accountName];
	alert.tag = 1;
	[alert show];
}

- (void)phoneTapped {
	[self beginChangeNumber];
}

- (void)usernameTapped {
	[self pushUsernamesScreen];
}

- (void)publicLinkTapped {
	if (!self.publicLink.length)
		return;
	TGQRCodeViewController *code = [[TGQRCodeViewController alloc]
		initWithLink:self.publicLink
			 caption:nil];
	if (self.navigationController)
		[self.navigationController pushViewController:code animated:YES];
	else
		[UIPasteboard generalPasteboard].string = self.publicLink;
}

- (void)photosTapped {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Privacy_ProfilePhoto()
					  delegate:self
				   otherTitles:@[ TGStr_Media_ChooseFromGallery(),
					   TGStr_Privacy_ProfilePhoto_SetPublicPhoto(),
					   TGStr_Login_InfoDeletePhoto() ]
			  destructiveIndex:2
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 11;
	[self showSheet:sheet forRow:@"photos"];
}

- (void)birthdayTapped {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Settings_Birthday()
					  delegate:self
				   otherTitles:@[ TGStr_Settings_Birthday_Add(),
					   TGStr_Settings_Birthday_Remove() ]
			  destructiveIndex:1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 12;
	[self showSheet:sheet forRow:@"birthday"];
}

- (void)personalChannelTapped {
	[self showPersonalChatSheet];
}

- (void)colourTapped {
	if (self.navigationController)
		[self.navigationController pushViewController:[[TGColourViewController alloc] init]
											 animated:YES];
}

- (void)emojiStatusTapped {
	if (!self.navigationController)
		return;
	UIViewController *destination = [TGSettingsService isPremiumAccount]
		? (UIViewController *)[[TGEmojiStatusPickerViewController alloc] init]
		: (UIViewController *)[[TGPremiumViewController alloc] init];
	[self.navigationController pushViewController:destination animated:YES];
}

- (void)profileMusicTapped {
	if (self.navigationController)
		[self.navigationController pushViewController:
				[[TGProfileAudioViewController alloc] init]
											 animated:YES];
}

- (void)loginEmailTapped {
	[self askForEmailWithTitle:TGStr_PrivacySettings_LoginEmail() tag:4];
}

- (void)verifyEmailTapped {
	[self askForEmailWithTitle:TGStr_LoginEmail_Title() tag:6];
}

- (void)askForEmailWithTitle:(NSString *)title tag:(NSInteger)tag {
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:title
				  message:TGStr_LoginEmail_Description()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_Next(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].keyboardType = UIKeyboardTypeEmailAddress;
	alert.tag = tag;
	[alert show];
}

- (void)pushUsernamesScreen {
	if (!self.usernames) {
		[[[TGAlertView alloc] initWithTitle:nil message:TGStr_Error_UnreadableData() cancelButtonTitle:TGStr_Common_OK()
							  okButtonTitle:nil completionBlock:nil] show];
		return;
	}
	TGAccountUsernamesViewController *screen = [[TGAccountUsernamesViewController alloc]
		initWithActiveUsernames:self.usernames.activeUsernames
			  disabledUsernames:self.usernames.disabledUsernames
			   editableUsername:self.usernames.editableUsername];
	__weak typeof(self) weakSelf = self;
	screen.onChanged = ^(NSArray *newActive, NSArray *newDisabled) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.usernames = TGAccountUsernamesWithLists(strongSelf.usernames, newActive, newDisabled);
		[strongSelf refreshScreen];
	};
	if (self.navigationController)
		[self.navigationController pushViewController:screen animated:YES];
}

- (void)showPersonalChatSheet {
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService suitablePersonalChatsWithCompletion:^(NSArray *chats, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.isViewLoaded || !strongSelf.view.window)
			return;
		if (error != nil) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotLoadPersonalChats()
						   seconds:2
						  onCommit:nil];
			return;
		}
		NSMutableArray *picks = [NSMutableArray array];
		for (id chat in ([chats isKindOfClass:[NSArray class]] ? chats : @[])) {
			if (![chat isKindOfClass:[NSDictionary class]])
				continue;
			[picks addObject:chat];
			if (picks.count >= 8)
				break;
		}
		[strongSelf showPersonalChatSheetWithPicks:picks];
	}];
}

- (void)showPersonalChatSheetWithPicks:(NSArray *)picks {
	self.chatPicks = picks;

	NSMutableArray *titles = [NSMutableArray array];
	for (NSDictionary *chat in picks) {
		NSString *title = [chat[@"title"] isKindOfClass:[NSString class]]
			? chat[@"title"]
			: TGStr_ChatList_UnnamedChat();
		[titles addObject:title];
	}
	[titles addObject:TGStr_Stickers_SuggestNone()];
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Settings_PersonalChannelItem()
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 13;
	[self showSheet:sheet forRow:@"personal_channel"];
}

- (void)beginChangeNumber {
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService callingCodePrefillWithCompletion:^(NSString *prefill, TDError *error) {
		if (error) {
			[weakSelf reportResult:NO title:TGStr_Settings_PhoneNumber() success:nil failure:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			return;
		}
		[weakSelf askForNewNumberPrefilled:prefill];
	}];
}

- (void)askForNewNumberPrefilled:(NSString *)prefill {
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_ChangePhoneNumberNumber_Title()
				  message:TGStr_ChangePhoneNumberNumber_Help()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_Next(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].keyboardType = UIKeyboardTypePhonePad;
	[alert textFieldAtIndex:0].text = prefill;
	alert.tag = 2;
	[alert show];
}

- (void)askForCodeWithTag:(NSInteger)tag description:(NSString *)description {
	[self askForCodeWithTag:tag description:description allowResend:YES];
}

- (NSString *)numberCodeResendButtonTitle {
	return self.numberCodeNextTitle.length ? self.numberCodeNextTitle : TGStr_Conversation_MessageDialogRetry();
}

- (void)askForCodeWithTag:(NSInteger)tag description:(NSString *)description allowResend:(BOOL)allowResend {
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_Login_EnterCodeSMSTitle()
				  message:description.length ? description : TGStr_ChangePhoneNumberCode_Help()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].keyboardType = UIKeyboardTypeNumbersAndPunctuation;
	NSMutableArray *roles = [NSMutableArray array];
	[alert addButtonWithTitle:TGStr_SensitiveContent_Enable_Confirm()];
	[roles addObject:@(TGAccountCodeButtonConfirm)];
	if (allowResend) {
		[alert addButtonWithTitle:tag == 3 ? [self numberCodeResendButtonTitle] : TGStr_Conversation_MessageDialogRetry()];
		[roles addObject:@(tag == 3 ? TGAccountCodeButtonResend : TGAccountCodeButtonRetry)];
	}
	if (tag == 3) {
		[alert addButtonWithTitle:TGStr_Login_HaveNotReceivedCodeInternal()];
		[roles addObject:@(TGAccountCodeButtonMissingCode)];
	}
	self.codeAlertButtonRoles = roles;
	alert.tag = tag;
	[alert show];
}

- (void)stopNumberCodeCountdown {
	[self.numberCodeResendCountdown stop];
	self.numberCodeResendCountdown = nil;
	self.numberCodeResendSeconds = 0;
}

- (void)beginNumberCodeCountdownWithSeconds:(NSInteger)seconds {
	[self.numberCodeResendCountdown stop];
	self.numberCodeResendCountdown = nil;
	self.numberCodeResendSeconds = seconds > 0 ? seconds : 0;
	if (seconds <= 0)
		return;
	__weak typeof(self) weakSelf = self;
	TGResendCountdown *countdown = [[TGResendCountdown alloc] init];
	countdown.onTick = ^(NSInteger secondsRemaining) {
		weakSelf.numberCodeResendSeconds = secondsRemaining;
	};
	countdown.onFinished = ^{
		weakSelf.numberCodeResendSeconds = 0;
	};
	self.numberCodeResendCountdown = countdown;
	[countdown startWithSeconds:seconds];
}

- (void)reportResult:(BOOL)ok title:(NSString *)title
			 success:(NSString *)success
			 failure:(NSString *)failure {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:title
						 message:(ok ? success : failure)delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex) {
		if (alertView.tag == 3)
			[self stopNumberCodeCountdown];
		return;
	}
	NSString *typed = alertView.alertViewStyle == UIAlertViewStylePlainTextInput
		? [alertView textFieldAtIndex:0].text
		: @"";
	typed = [typed stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceCharacterSet]];

	if (alertView.tag == 1) {
		[self submitTypedName:typed];
		return;
	}

	if (alertView.tag == 2) {
		[self submitTypedNumber:typed];
		return;
	}

	if (alertView.tag == 3) {
		[self submitTypedNumberCode:typed
						  fromAlert:alertView
							atIndex:buttonIndex];
		return;
	}

	if (alertView.tag == 4 || alertView.tag == 6) {
		[self submitTypedEmail:typed login:(alertView.tag == 4)];
		return;
	}

	if (alertView.tag == 5 || alertView.tag == 7) {
		[self submitTypedEmailCode:typed
							 login:(alertView.tag == 5)
						 fromAlert:alertView
						   atIndex:buttonIndex];
		return;
	}
}

- (void)submitTypedName:(NSString *)typed {
	if (!typed.length)
		return;
	__weak typeof(self) weakSelf = self;
	NSRange space = [typed rangeOfString:@" "];
	NSString *first = space.location == NSNotFound
		? typed
		: [typed substringToIndex:space.location];
	NSString *last = space.location == NSNotFound
		? @""
		: [typed substringFromIndex:space.location + 1];
	[TGAccountInfoService setFirstName:first lastName:last completion:^(TDError *error) {
		if (!error)
			[weakSelf reload];
		else
			[weakSelf reportResult:NO title:TGStr_EditProfile_Title() success:nil
						   failure:TGStr_Settings_TelegramWouldNotTakeThatName()];
	}];
}

- (void)submitTypedNumber:(NSString *)typed {
	if (!typed.length)
		return;
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService sendChangePhoneNumberCode:typed completion:^(TDAuthenticationCodeInfo *info, TDError *error) {
		if (error) {
			NSString *failure = TGFriendlyErrorText(error.message, TGStr_Settings_ThatNumberWasRefused());
			if ([error.message isEqualToString:@"PHONE_NUMBER_OCCUPIED"])
				failure = TGStr_Settings_PhoneNumberOccupied();
			else if ([error.message isEqualToString:@"PHONE_NUMBER_INVALID"])
				failure = TGStr_Settings_PhoneNumberInvalid();
			[weakSelf reportResult:NO title:TGStr_Settings_PhoneNumber() success:nil
						   failure:failure];
			return;
		}
		NSString *text = TGAccountCodeDescription(info.type, info.phoneNumber);
		NSString *nextTitle = TGAccountNextTitle(info.nextType);
		weakSelf.numberCodeDescription = text;
		weakSelf.numberCodeNextTitle = nextTitle.length ? nextTitle : nil;
		[weakSelf beginNumberCodeCountdownWithSeconds:info.timeout];
		[weakSelf askForCodeWithTag:3 description:text allowResend:weakSelf.numberCodeResendSeconds <= 0];
	}];
}

- (TGAccountCodeButton)codeAlertButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex < 1 || buttonIndex > (NSInteger)self.codeAlertButtonRoles.count)
		return TGAccountCodeButtonConfirm;
	return (TGAccountCodeButton)[self.codeAlertButtonRoles[(NSUInteger)(buttonIndex - 1)] integerValue];
}

- (void)submitTypedNumberCode:(NSString *)typed
					fromAlert:(UIAlertView *)alertView
					  atIndex:(NSInteger)buttonIndex {
	__weak typeof(self) weakSelf = self;

	switch ([self codeAlertButtonAtIndex:buttonIndex]) {
		case TGAccountCodeButtonResend: {
			if (self.numberCodeResendSeconds > 0) {
				[weakSelf askForCodeWithTag:3 description:weakSelf.numberCodeDescription allowResend:NO];
				return;
			}
			[TGAccountInfoService resendChangePhoneNumberCodeWithCompletion:
					^(TDAuthenticationCodeInfo *info, TDError *error) {
						if (error) {
							[weakSelf reportResult:NO title:TGStr_Settings_PhoneNumber() success:nil
										   failure:TGStr_PrivacySettings_CodeCouldNotBeSentAgain()];
							return;
						}
						NSString *text = TGAccountCodeDescription(info.type, info.phoneNumber);
						NSString *nextTitle = TGAccountNextTitle(info.nextType);
						weakSelf.numberCodeDescription = text;
						weakSelf.numberCodeNextTitle = nextTitle.length ? nextTitle : nil;
						[weakSelf beginNumberCodeCountdownWithSeconds:info.timeout];
						[weakSelf askForCodeWithTag:3 description:text allowResend:weakSelf.numberCodeResendSeconds <= 0];
					}];
			return;
		}
		case TGAccountCodeButtonMissingCode: {
			[TGAccountInfoService reportPhoneNumberCodeMissingWithMobileNetworkCode:@"" completion:^(__unused TDOk *ok, TDError *error) {
				[weakSelf reportResult:!error title:TGStr_Settings_PhoneNumber()
							   success:TGStr_Settings_TelegramWasToldTheCodeNeverArrived()
							   failure:TGFriendlyErrorText(error.message, TGStr_Settings_TelegramWouldNotTakeThatReport())];
			}];
			return;
		}
		case TGAccountCodeButtonConfirm:
		case TGAccountCodeButtonRetry:
			break;
	}
	if (!typed.length)
		return;
	[TGAccountInfoService checkPhoneNumberCode:typed completion:^(__unused TDOk *ok, TDError *error) {
		if (!error) {
			[weakSelf stopNumberCodeCountdown];
			[weakSelf reload];
			[weakSelf reportResult:YES title:TGStr_Settings_PhoneNumber()
						   success:TGStr_Settings_TheAccountIsOnTheNewNumber()
						   failure:nil];
			return;
		}
		[weakSelf reportResult:NO title:TGStr_Settings_PhoneNumber() success:nil
					   failure:TGFriendlyErrorText(error.message, TGStr_Settings_ThatCodeWasNotAccepted())];
	}];
}

- (void)submitTypedEmail:(NSString *)typed login:(BOOL)login {
	if (!typed.length)
		return;
	__weak typeof(self) weakSelf = self;
	void (^sent)(TDEmailAddressAuthenticationCodeInfo *, TDError *) = ^(TDEmailAddressAuthenticationCodeInfo *info, TDError *error) {
		NSString *pattern = error ? nil : info.emailAddressPattern;
		NSInteger length = info.length;
		if (!pattern.length) {
			[weakSelf reportResult:NO title:TGStr_CheckoutInfo_ReceiverInfoEmail() success:nil
						   failure:TGStr_Settings_ThatAddressWasRefused()];
			return;
		}
		[weakSelf askForCodeWithTag:(login ? 5 : 7)
						description:TGStr_Settings_CodeCharacterCountSentTo((long)length, pattern)];
	};
	if (login)
		[TGAccountInfoService setLoginEmailAddress:typed completion:sent];
	else
		[TGAccountInfoService sendEmailAddressVerificationCode:typed completion:sent];
}

- (void)submitTypedEmailCode:(NSString *)typed
					   login:(BOOL)login
				   fromAlert:(UIAlertView *)alertView
					 atIndex:(NSInteger)buttonIndex {
	__weak typeof(self) weakSelf = self;

	void (^sent)(TDEmailAddressAuthenticationCodeInfo *, TDError *) = ^(TDEmailAddressAuthenticationCodeInfo *info, TDError *error) {
		NSString *pattern = error ? nil : info.emailAddressPattern;
		NSInteger length = info.length;
		if (!pattern.length) {
			[weakSelf reportResult:NO title:TGStr_CheckoutInfo_ReceiverInfoEmail() success:nil
						   failure:TGStr_PrivacySettings_CodeCouldNotBeSentAgain()];
			return;
		}
		[weakSelf askForCodeWithTag:(login ? 5 : 7)
						description:TGStr_Settings_CodeCharacterCountSentTo((long)length, pattern)];
	};
	switch ([self codeAlertButtonAtIndex:buttonIndex]) {
		case TGAccountCodeButtonRetry: {
			if (login)
				[TGAccountInfoService resendLoginEmailAddressCodeWithCompletion:sent];
			else
				[TGAccountInfoService resendEmailAddressVerificationCodeWithCompletion:sent];
			return;
		}
		case TGAccountCodeButtonConfirm:
		case TGAccountCodeButtonResend:
		case TGAccountCodeButtonMissingCode:
			break;
	}
	if (!typed.length)
		return;
	void (^checked)(TDError *) = ^(TDError *error) {
		[weakSelf reportResult:!error title:TGStr_CheckoutInfo_ReceiverInfoEmail()
					   success:TGStr_Settings_TheAddressIsConfirmed()
					   failure:TGStr_Settings_ThatCodeWasNotAccepted()];
	};
	if (login)
		[TGAccountInfoService checkLoginEmailAddressCode:typed completion:checked];
	else
		[TGAccountInfoService checkEmailAddressVerificationCode:typed completion:checked];
}

- (void)showBirthdayDatePickerSheet {
	NSInteger day = 0, month = 0, year = 0;
	NSArray *parts = [self.birthdayValue componentsSeparatedByString:@"."];
	if (parts.count >= 2) {
		day = [parts[0] integerValue];
		month = [parts[1] integerValue];
	}
	if (parts.count >= 3)
		year = [parts[2] integerValue];

	TGActionSheet *sheet = [[TGActionSheet alloc]
				 initWithTitle:nil
					  delegate:self
			 cancelButtonTitle:nil
		destructiveButtonTitle:nil
			 otherButtonTitles:nil];
	sheet.actionSheetStyle = UIActionSheetStyleBlackTranslucent;
	sheet.tag = 14;

	CGFloat sheetWidth = self.navigationController.view.bounds.size.width;
	if (sheetWidth < 1.0f)
		sheetWidth = self.view.bounds.size.width;

	UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, sheetWidth, 44)];
	bar.barStyle = UIBarStyleBlackTranslucent;
	UIBarButtonItem *cancel = [[UIBarButtonItem alloc]
		initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
							 target:self
							 action:@selector(dismissBirthdaySheet)];
	UIBarButtonItem *space = [[UIBarButtonItem alloc]
		initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace
							 target:nil
							 action:nil];
	UIBarButtonItem *done = [[UIBarButtonItem alloc]
		initWithTitle:TGStr_Conversation_LinkDialogSave()
				style:UIBarButtonItemStyleDone
			   target:self
			   action:@selector(submitBirthdayFromPicker)];
	bar.items = @[ cancel, space, done ];
	[sheet addSubview:bar];

	UISwitch *hideYearSwitch = [[UISwitch alloc] init];
	hideYearSwitch.on = day > 0 && year == 0;
	hideYearSwitch.frame = CGRectMake(sheetWidth - hideYearSwitch.frame.size.width - 16,
		44 + (44 - hideYearSwitch.frame.size.height) / 2,
		hideYearSwitch.frame.size.width, hideYearSwitch.frame.size.height);
	[sheet addSubview:hideYearSwitch];
	self.birthdayHideYearSwitch = hideYearSwitch;

	UILabel *hideYearLabel = [[UILabel alloc] initWithFrame:
			CGRectMake(16, 44, sheetWidth - hideYearSwitch.frame.size.width - 32, 44)];
	hideYearLabel.backgroundColor = [UIColor clearColor];
	hideYearLabel.textColor = [UIColor whiteColor];
	hideYearLabel.font = [UIFont systemFontOfSize:15];
	hideYearLabel.text = TGStr_SuggestBirthdate_Accept_HideYear();
	[sheet addSubview:hideYearLabel];

	NSDateComponents *comps = [[NSDateComponents alloc] init];
	comps.day = day > 0 ? day : 1;
	comps.month = month > 0 ? month : 1;
	comps.year = year > 0 ? year : 2000;
	NSDate *initialDate = [[NSCalendar currentCalendar] dateFromComponents:comps] ?: [NSDate date];

	UIDatePicker *picker = [[UIDatePicker alloc] initWithFrame:
			CGRectMake(0, 88, sheetWidth, 216)];
	picker.datePickerMode = UIDatePickerModeDate;
	picker.maximumDate = [NSDate date];
	picker.date = initialDate;
	[sheet addSubview:picker];
	self.birthdayPicker = picker;
	self.birthdaySheet = sheet;

	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.navigationController.view.bounds), CGRectGetMidY(self.navigationController.view.bounds), 1, 1)
					 inView:self.navigationController.view];
	[sheet setBounds:CGRectMake(0, 0, sheetWidth, 364)];
}

- (void)dismissBirthdaySheet {
	[self.birthdaySheet dismissWithClickedButtonIndex:-1 animated:YES];
	self.birthdaySheet = nil;
	self.birthdayPicker = nil;
	self.birthdayHideYearSwitch = nil;
}

- (void)submitBirthdayFromPicker {
	NSDate *date = self.birthdayPicker.date;
	BOOL hideYear = self.birthdayHideYearSwitch.on;
	[self.birthdaySheet dismissWithClickedButtonIndex:-1 animated:YES];
	self.birthdaySheet = nil;
	self.birthdayPicker = nil;
	self.birthdayHideYearSwitch = nil;
	if (!date)
		return;

	NSDateComponents *parts = [[NSCalendar currentCalendar]
		components:(NSDayCalendarUnit | NSMonthCalendarUnit | NSYearCalendarUnit)
		  fromDate:date];
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService setBirthdateDay:parts.day month:parts.month year:(hideYear ? 0 : parts.year)
				 completion:^(TDError *error) {
					 if (!error)
						 [weakSelf reload];
					 else
						 [weakSelf reportResult:NO title:TGStr_Settings_Birthday() success:nil
										failure:TGStr_Settings_TelegramWouldNotTakeThatDate()];
				 }];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex)
		return;

	if (sheet.tag == 11) {
		[self handleProfilePhotoSheetAtIndex:index];
		return;
	}

	if (sheet.tag == 12) {
		[self handleBirthdaySheetAtIndex:index];
		return;
	}

	if (sheet.tag == 13)
		[self setPersonalChatFromPickAtIndex:index];
}

- (void)handleProfilePhotoSheetAtIndex:(NSInteger)index {
	__weak typeof(self) weakSelf = self;
	if (index == 0 || index == 1) {
		if (![UIImagePickerController isSourceTypeAvailable:
					UIImagePickerControllerSourceTypePhotoLibrary]) {
			[self reportResult:NO title:TGStr_Privacy_ProfilePhoto() success:nil
					   failure:TGStr_Chat_ThereIsNoPhotoLibraryOn()];
			return;
		}
		self.pickingPublicPhoto = (index == 1);
		UIImagePickerController *picker = [[UIImagePickerController alloc] init];
		picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
		picker.delegate = self;
		picker.allowsEditing = YES;
		[self showPicker:picker];
		return;
	}
	if (!self.photos.count) {
		[self reportResult:NO title:TGStr_Privacy_ProfilePhoto() success:nil
				   failure:TGStr_Settings_ThereIsNoProfilePhotoToRemove()];
		return;
	}
	long long currentPhotoId = self.photos.firstObject.identifier;
	[TGAccountInfoService deleteProfilePhotoWithProfilePhotoId:currentPhotoId completion:^(__unused TDOk *ok, TDError *error) {
		if (!error)
			[weakSelf reload];
		else
			[weakSelf reportResult:NO title:TGStr_Privacy_ProfilePhoto() success:nil
						   failure:TGStr_Settings_ThePhotoCouldNotBeRemoved()];
	}];
}

- (void)handleBirthdaySheetAtIndex:(NSInteger)index {
	__weak typeof(self) weakSelf = self;
	if (index == 0) {
		[self showBirthdayDatePickerSheet];
		return;
	}
	[TGAccountInfoService setBirthdate:nil completion:^(__unused TDOk *ok, TDError *error) {
		if (!error)
			[weakSelf reload];
		else
			[weakSelf reportResult:NO title:TGStr_Settings_Birthday() success:nil
						   failure:TGStr_Settings_TheBirthdayCouldNotBeCleared()];
	}];
}

- (void)setPersonalChatFromPickAtIndex:(NSInteger)index {
	__weak typeof(self) weakSelf = self;
	int64_t chatId = 0;
	if ((NSUInteger)index < self.chatPicks.count) {
		NSDictionary *chat = self.chatPicks[index];
		chatId = [chat[@"id"] longLongValue];
	}
	[TGAccountInfoService setPersonalChatWithChatId:chatId completion:^(__unused TDOk *ok, TDError *error) {
		if (!error)
			[weakSelf reload];
		else
			[weakSelf reportResult:NO title:TGStr_Settings_PersonalChannelItem() success:nil
						   failure:TGStr_Settings_TelegramWouldNotFeatureThatChat()];
	}];
}

- (void)showPicker:(UIImagePickerController *)picker {
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad || picker.sourceType == UIImagePickerControllerSourceTypeCamera) {
		[self presentViewController:picker animated:YES completion:nil];
		return;
	}
	[self dismissPickerPopover];
	UIPopoverController *popover =
		[[UIPopoverController alloc] initWithContentViewController:picker];
	self.pickerPopover = popover;
	[popover presentPopoverFromRect:[self anchorRectForRowWithIdentifier:@"photos"]
							 inView:self.tableView
		   permittedArrowDirections:UIPopoverArrowDirectionAny
						   animated:YES];
}

- (void)showSheet:(UIActionSheet *)sheet forRow:(NSString *)identifier {
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad) {
		[sheet tg_showFromRect:[self anchorRectForRowWithIdentifier:identifier] inView:self.tableView];
		return;
	}
	[sheet showFromRect:[self anchorRectForRowWithIdentifier:identifier] inView:self.tableView animated:YES];
}

- (CGRect)anchorRectForRowWithIdentifier:(NSString *)identifier {
	CGRect rect = [self rectForRowWithIdentifier:identifier];
	if (CGRectIsNull(rect) || CGRectIsEmpty(rect))
		return CGRectMake(CGRectGetMidX(self.tableView.bounds), CGRectGetMidY(self.tableView.bounds), 1, 1);
	return rect;
}

- (BOOL)dismissPickerPopover {
	if (!self.pickerPopover)
		return NO;
	[self.pickerPopover dismissPopoverAnimated:YES];
	self.pickerPopover = nil;
	return YES;
}

- (void)imagePickerController:(UIImagePickerController *)picker
	didFinishPickingMediaWithInfo:(NSDictionary *)info {
	if (![self dismissPickerPopover])
		[picker dismissViewControllerAnimated:YES completion:nil];
	UIImage *image = info[UIImagePickerControllerEditedImage];
	if (!image)
		image = info[UIImagePickerControllerOriginalImage];
	if (!image)
		return;

	BOOL asPublic = self.pickingPublicPhoto;
	self.pickingPublicPhoto = NO;

	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
		[NSString stringWithFormat:@"tg-profile-photo-%@.jpg", [[NSUUID UUID] UUIDString]]];
	TGStageEncodedFile(^NSData * {
		CGSize size = image.size;
		CGFloat limit = 640.0f;
		CGFloat scale = MIN(1.0f, MIN(limit / MAX(size.width, 1.0f), limit / MAX(size.height, 1.0f)));
		UIImage *sized = image;
		if (scale < 1.0f || image.imageOrientation != UIImageOrientationUp) {
			CGSize target = CGSizeMake(floor(size.width * scale),
				floor(size.height * scale));
			sized = TGRenderImage(target, YES, 1.0f, ^{
				[image drawInRect:CGRectMake(0, 0, target.width, target.height)];
			}) ?: image;
		}
		return UIImageJPEGRepresentation(sized, 0.8f);
	}, path, ^(NSString *staged) {
		if (!staged) {
			[self reportResult:NO title:TGStr_Privacy_ProfilePhoto() success:nil
					   failure:TGStr_Settings_ThePictureCouldNotBePrepared()];
			return;
		}

		__weak typeof(self) weakSelf = self;
		[TGAccountInfoService setProfilePhotoAtPath:staged public:asPublic completion:^(TDError *error) {
			[[NSFileManager defaultManager] removeItemAtPath:staged error:NULL];
			if (error) {
				[weakSelf reportResult:NO title:TGStr_Privacy_ProfilePhoto() success:nil
							   failure:TGStr_Settings_TelegramWouldNotTakeThatPicture()];
				return;
			}
			[weakSelf reload];
			if (asPublic)
				[weakSelf reportResult:YES title:TGStr_UserInfo_PublicPhoto()
							   success:TGStr_Privacy_ProfilePhoto_PublicPhotoInfo()
							   failure:nil];
		}];
	});
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	self.pickingPublicPhoto = NO;
	if (![self dismissPickerPopover])
		[picker dismissViewControllerAnimated:YES completion:nil];
}

@end
