#import "TGFlavorHooks.h"
#import "TGAlertView.h"
#import "TGStrings.h"

static void TGDemoRefuseOutwardAction(void) {
	UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Demo" message:@"Not available in demo" delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil];
	[alert show];
}

void TGOutwardOpenURL(__unused NSURL *url) {
	TGDemoRefuseOutwardAction();
}

void TGOutwardShare(__unused UIViewController *presenter, __unused NSArray *items) {
	TGDemoRefuseOutwardAction();
}

BOOL TGOutwardPresentSMSComposer(__unused UIViewController *presenter, __unused NSArray *recipients, __unused NSString *body, __unused id delegate) {
	TGDemoRefuseOutwardAction();
	return YES;
}

void TGOutwardPresentContactPicker(__unused UIViewController *presenter, __unused id delegate) {
	[[[TGAlertView alloc] initWithTitle:TGStr_AccessDenied_Title()
								message:TGStr_AccessDenied_Contacts()
							   delegate:nil
					  cancelButtonTitle:TGStr_Common_OK()
					  otherButtonTitles:nil] show];
}

ABAuthorizationStatus TGOutwardContactsAuthorizationStatus(void) {
	return kABAuthorizationStatusDenied;
}

ABAddressBookRef TGOutwardCreateAddressBook(void) {
	return NULL;
}

NSError *TGOutwardWebLoadError(void) {
	return [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorNotConnectedToInternet userInfo:nil];
}

UIView *TGSettingsFooterView(CGFloat width) {
	UIView *footer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 60)];
	UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(0, 16, width, 20)];
	label.text = @"DEMO";
	label.font = [UIFont boldSystemFontOfSize:13];
	label.textColor = [UIColor grayColor];
	label.backgroundColor = [UIColor clearColor];
	label.textAlignment = NSTextAlignmentCenter;
	label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[footer addSubview:label];
	return footer;
}
