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
