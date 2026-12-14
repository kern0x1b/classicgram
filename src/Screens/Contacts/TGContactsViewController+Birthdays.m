#import "TDUser.h"
#import "TGContactsViewController.h"
#import "TGContactsViewControllerInternal.h"
#import "TGFlatActionCell.h"
#import "TGContactRowCell.h"
#import "TGInviteFriendsViewController.h"
#import "TGContactsService.h"
#import "TGIcons.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGImageDecode.h"
#import "TGNewContactViewController.h"
#import "RootViewController.h"
#import "UIView+SafeTint.h"
#import "TGEmoji.h"
#import <QuartzCore/QuartzCore.h>
#import <AddressBook/AddressBook.h>
#import <dlfcn.h>
#import "TGAlertView.h"
#import "TGDatePickerSheet.h"
#import "TGFlattenContacts.h"
#import "TGSnackbar.h"

@implementation TGContactsViewController (Birthdays)

- (NSString *)birthdayTextFrom:(TDBirthdate *)birthdate {
	NSString *text = TGBirthdateText(birthdate);
	if (!text.length)
		return nil;
	return TGBirthdateIsToday(birthdate)
		? TGStr_Contacts_BirthdayToday(text)
		: text;
}

- (void)showBirthdayPickerForUser:(TDUser *)u {
	TGDatePickerSheet *sheet = [[TGDatePickerSheet alloc] initWithDatePickerMode:UIDatePickerModeDate];
	sheet.maximumDate = [NSDate date];
	sheet.doneTitle = TGStr_UserInfo_SuggestPhoto_AlertSuggest();
	__weak typeof(self) weakSelf = self;
	sheet.completion = ^(TGDatePickerSheet *picked, TGDatePickerSheetAction action) {
		if (action == TGDatePickerSheetActionDone)
			[weakSelf sendBirthdaySuggestionToUser:u date:picked.date];
	};
	CGRect anchor = [self rectForUserRow:u];
	if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad && CGRectIsNull(anchor))
		return;
	[sheet showFromRect:anchor inView:self.tableView];
}

- (void)showBirthdayPickerWithDoneTitle:(NSString *)doneTitle
								 action:(SEL)action
							initialDate:(NSDate *)initialDate {
	TGActionSheet *sheet = [[TGActionSheet alloc]
				 initWithTitle:nil
					  delegate:self
			 cancelButtonTitle:nil
		destructiveButtonTitle:nil
			 otherButtonTitles:nil];
	sheet.actionSheetStyle = UIActionSheetStyleBlackTranslucent;
	sheet.tag = 6;

	CGFloat sheetWidth = self.navigationController.view.bounds.size.width;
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
		initWithTitle:doneTitle
				style:UIBarButtonItemStyleDone
			   target:self
			   action:action];
	bar.items = @[ cancel, space, done ];
	[sheet addSubview:bar];

	UIDatePicker *picker = [[UIDatePicker alloc] initWithFrame:
			CGRectMake(0, 44, sheetWidth, 216)];
	picker.datePickerMode = UIDatePickerModeDate;
	picker.maximumDate = [NSDate date];
	if (initialDate)
		picker.date = initialDate;
	[sheet addSubview:picker];
	self.birthdayPicker = picker;
	self.birthdaySheet = sheet;

	UIView *presentationHost = self.navigationController.view;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(presentationHost.bounds), CGRectGetMidY(presentationHost.bounds), 1, 1)
					 inView:presentationHost];
	[sheet setBounds:CGRectMake(0, 0, sheetWidth, 320)];
}

- (void)dismissBirthdaySheet {
	[self.birthdaySheet dismissWithClickedButtonIndex:-1 animated:YES];
	self.birthdaySheet = nil;
	self.birthdayPicker = nil;
	self.birthdayUser = nil;
}

- (void)sendBirthdaySuggestion {
	TDUser *u = self.birthdayUser;
	NSDate *date = self.birthdayPicker.date;
	[self.birthdaySheet dismissWithClickedButtonIndex:-1 animated:YES];
	self.birthdaySheet = nil;
	self.birthdayPicker = nil;
	self.birthdayUser = nil;
	if (!u || !date)
		return;
	NSDateComponents *parts = [[NSCalendar currentCalendar]
		components:(NSDayCalendarUnit | NSMonthCalendarUnit | NSYearCalendarUnit)
		  fromDate:date];
	__weak typeof(self) weakSelf = self;
	[TGContactsService suggestBirthdateToUser:u.identifier
										  day:parts.day
										month:parts.month
										 year:parts.year
								   completion:^(TDError *error) {
									   TGContactsViewController *strongSelf = weakSelf;
									   if (!strongSelf)
										   return;
									   if (error == nil) {
										   [TGSnackbar showInView:strongSelf.view text:TGStr_Contacts_BirthdaySuggested() seconds:2 onCommit:nil];
										   return;
									   }
									   [[[TGAlertView alloc] initWithTitle:TGStr_Contacts_Error_CouldNotSuggestBirthday()
																	message:nil
																  delegate:nil
														 cancelButtonTitle:TGStr_Common_OK()
														 otherButtonTitles:nil] show];
								   }];
}

@end
