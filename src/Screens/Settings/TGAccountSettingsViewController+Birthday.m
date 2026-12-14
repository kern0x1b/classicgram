#import "TGSnackbar.h"
#import "TGAccountDerivation.h"
#import "TGImageStaging.h"
#import "TDLib.h"
#import "TGGroupedCaption.h"
#import "TGListBackground.h"
#import "TGDatePickerSheet.h"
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

@implementation TGAccountSettingsViewController (Birthday)

- (void)showBirthdayDatePickerSheet {
	NSInteger day = 0, month = 0, year = 0;
	NSArray *parts = [self.birthdayValue componentsSeparatedByString:@"."];
	if (parts.count >= 2) {
		day = [parts[0] integerValue];
		month = [parts[1] integerValue];
	}
	if (parts.count >= 3)
		year = [parts[2] integerValue];

	NSDateComponents *comps = [[NSDateComponents alloc] init];
	comps.day = day > 0 ? day : 1;
	comps.month = month > 0 ? month : 1;
	comps.year = year > 0 ? year : 2000;
	NSDate *initialDate = [[NSCalendar currentCalendar] dateFromComponents:comps] ?: [NSDate date];

	TGDatePickerSheet *sheet = [[TGDatePickerSheet alloc] initWithDatePickerMode:UIDatePickerModeDate];
	sheet.maximumDate = [NSDate date];
	sheet.date = initialDate;
	sheet.doneTitle = TGStr_Conversation_LinkDialogSave();
	sheet.switchTitle = TGStr_SuggestBirthdate_Accept_HideYear();
	sheet.switchOn = day > 0 && year == 0;
	__weak typeof(self) weakSelf = self;
	sheet.completion = ^(TGDatePickerSheet *picked, TGDatePickerSheetAction action) {
		if (action == TGDatePickerSheetActionDone)
			[weakSelf submitBirthdayFromPicker:picked];
	};
	[sheet showFromRect:[self rectForRowWithIdentifier:@"birthday"] inView:self.tableView];
}

- (void)submitBirthdayFromPicker:(TGDatePickerSheet *)picker {
	NSDate *date = picker.date;
	BOOL hideYear = picker.switchOn;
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

@end
