#import "TGContactsViewControllerInternal.h"
#import "TGAlertView.h"
#import "TGStrings.h"

static void TGContactsAddressBookExternalChangeCallback(ABAddressBookRef addressBook, CFDictionaryRef info, void *context) {
	(void)addressBook;
	(void)info;
	TGContactsViewController *controller = (__bridge TGContactsViewController *)context;
	dispatch_async(dispatch_get_main_queue(), ^{
		[controller resyncAddressBookAfterExternalChange];
	});
}

@implementation TGContactsViewController (PhonebookAccess)

- (BOOL)phonebookAccessDenied {
#ifdef TG_DEMO
	return YES;
#else
	ABAuthorizationStatus status = ABAddressBookGetAuthorizationStatus();
	return status == kABAuthorizationStatusDenied || status == kABAuthorizationStatusRestricted;
#endif
}

- (BOOL)phonebookAccessUndetermined {
#ifdef TG_DEMO
	return NO;
#else
	return ABAddressBookGetAuthorizationStatus() == kABAuthorizationStatusNotDetermined;
#endif
}

- (BOOL)phonebookBannerVisible {
	return [self phonebookAccessDenied] && self.users.count > 0;
}

- (void)updatePhonebookAccess {
	BOOL deniedRaw = [self phonebookAccessDenied];
	BOOL showDeniedOverlay = deniedRaw && !self.users.count;
	BOOL askingForAccess = !deniedRaw && [self phonebookAccessUndetermined] && self.loaded && !self.users.count;
	if ([self phonebookBannerVisible] != self.phonebookBannerShown) {
		self.phonebookBannerShown = [self phonebookBannerVisible];
		[self refreshScreen];
	}
	if (!showDeniedOverlay && !askingForAccess) {
		if (self.phonebookAccessOverlay) {
			[self.phonebookAccessOverlay removeFromSuperview];
			self.phonebookAccessOverlay = nil;
			self.tableView.scrollEnabled = YES;
			[self refreshScreen];
		}
		return;
	}
	if (self.phonebookAccessOverlay)
		return;

	UIView *overlay = [self buildPhonebookAccessOverlayAskingForAccess:askingForAccess];
	[self.view addSubview:overlay];
	self.phonebookAccessOverlay = overlay;
	self.tableView.scrollEnabled = NO;
	[self refreshScreen];
	[self layoutPhonebookAccessOverlay];
}

- (void)phonebookDeniedBannerPressed {
	[[[TGAlertView alloc] initWithTitle:TGStr_AccessDenied_Title()
								message:TGStr_AccessDenied_Contacts()
							   delegate:nil
					  cancelButtonTitle:TGStr_Common_OK()
					  otherButtonTitles:nil] show];
}

- (void)requestPhonebookAccess {
	[self startAddressBookImport];
}

- (void)resyncAddressBookAfterExternalChange {
	if (self.pickerMode)
		return;
	if ([self phonebookAccessDenied] || [self phonebookAccessUndetermined])
		return;
	[self startAddressBookImport];
}

- (void)startObservingAddressBookExternalChanges {
	if (self.addressBookRef)
		return;
#ifdef TG_DEMO
	ABAddressBookRef book = NULL;
#else
	ABAddressBookRef book = ABAddressBookCreateWithOptions(NULL, NULL);
#endif
	if (!book)
		return;
	ABAddressBookRegisterExternalChangeCallback(book, TGContactsAddressBookExternalChangeCallback, (__bridge void *)self);
	self.addressBookRef = book;
}

- (void)stopObservingAddressBookExternalChanges {
	if (!self.addressBookRef)
		return;
	ABAddressBookUnregisterExternalChangeCallback(self.addressBookRef, TGContactsAddressBookExternalChangeCallback, (__bridge void *)self);
	CFRelease(self.addressBookRef);
	self.addressBookRef = NULL;
}

@end
