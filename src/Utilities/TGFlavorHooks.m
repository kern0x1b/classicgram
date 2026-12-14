#import "TGFlavorHooks.h"
#import <AddressBookUI/AddressBookUI.h>
#import <dlfcn.h>

@interface TGMessageComposerShim : UIViewController
+ (BOOL)canSendText;
- (void)setRecipients:(NSArray *)recipients;
- (void)setBody:(NSString *)body;
- (void)setMessageComposeDelegate:(id)delegate;
@end

static Class TGMessageComposerClass(void) {
	Class cls = NSClassFromString(@"MFMessageComposeViewController");
	if (cls)
		return cls;
	dlopen("/System/Library/Frameworks/MessageUI.framework/MessageUI", RTLD_LAZY);
	return NSClassFromString(@"MFMessageComposeViewController");
}

static BOOL TGCanSendSMS(void) {
	Class cls = TGMessageComposerClass();
	if (!cls || ![cls respondsToSelector:@selector(canSendText)])
		return NO;
	NSMethodSignature *signature = [cls methodSignatureForSelector:@selector(canSendText)];
	if (!signature)
		return NO;
	NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
	invocation.selector = @selector(canSendText);
	invocation.target = cls;
	[invocation invoke];
	BOOL result = NO;
	[invocation getReturnValue:&result];
	return result;
}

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
	Class composerClass = TGCanSendSMS() ? TGMessageComposerClass() : nil;
	if (!composerClass)
		return NO;
	TGMessageComposerShim *composer = [[composerClass alloc] init];
	if (!composer)
		return NO;
	if ([composer respondsToSelector:@selector(setRecipients:)])
		[composer setRecipients:recipients];
	if (body.length && [composer respondsToSelector:@selector(setBody:)])
		[composer setBody:body];
	if ([composer respondsToSelector:@selector(setMessageComposeDelegate:)])
		[composer setMessageComposeDelegate:delegate];
	[presenter presentModalViewController:composer animated:YES];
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
