#import "TGFlavorHooks.h"
#import <AddressBookUI/AddressBookUI.h>
#import <MessageUI/MessageUI.h>

void TGOutwardOpenURL(NSURL *url) {
	[[UIApplication sharedApplication] openURL:url];
}

void TGOutwardShare(UIViewController *presenter, NSArray *items) {
	UIActivityViewController *sheet = [[UIActivityViewController alloc]
		initWithActivityItems:items
		applicationActivities:nil];
	[presenter presentViewController:sheet animated:YES completion:nil];
}

BOOL TGOutwardPresentSMSComposer(UIViewController *presenter, NSArray *recipients, NSString *body, id delegate) {
	if (![MFMessageComposeViewController canSendText])
		return NO;
	MFMessageComposeViewController *composer = [[MFMessageComposeViewController alloc] init];
	composer.recipients = recipients;
	if (body.length)
		composer.body = body;
	composer.messageComposeDelegate = delegate;
	if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad)
		composer.modalPresentationStyle = UIModalPresentationPageSheet;
	[presenter presentViewController:composer animated:YES completion:nil];
	return YES;
}

void TGOutwardPresentContactPicker(UIViewController *presenter, id delegate) {
	ABPeoplePickerNavigationController *picker =
		[[ABPeoplePickerNavigationController alloc] init];
	picker.peoplePickerDelegate = delegate;
	picker.displayedProperties = @[ @(kABPersonPhoneProperty) ];
	[presenter presentViewController:picker animated:YES completion:nil];
}

ABAuthorizationStatus TGOutwardContactsAuthorizationStatus(void) {
	return ABAddressBookGetAuthorizationStatus();
}

ABAddressBookRef TGOutwardCreateAddressBook(void) {
	return ABAddressBookCreateWithOptions(NULL, NULL);
}

NSError *TGOutwardWebLoadError(void) {
	return nil;
}

UIView *TGSettingsFooterView(__unused CGFloat width) {
	return nil;
}
