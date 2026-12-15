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

@implementation TGAccountSettingsViewController (AlertPrompts)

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

- (TGAccountCodeButton)codeAlertButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex < 1 || buttonIndex > (NSInteger)self.codeAlertButtonRoles.count)
		return TGAccountCodeButtonConfirm;
	return (TGAccountCodeButton)[self.codeAlertButtonRoles[(NSUInteger)(buttonIndex - 1)] integerValue];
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

@end
