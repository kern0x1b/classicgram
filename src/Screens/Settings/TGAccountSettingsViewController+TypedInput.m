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

@implementation TGAccountSettingsViewController (TypedInput)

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

@end
