#import "TGChatViewController.h"
#import "TGMessageModel.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+Messages.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGRichText.h"
#import "TGTheme.h"
#import "TGSnackbar.h"
#import "TGActionSheet.h"
#import "TGPopupMenu.h"
#import "TGForwardPicker.h"
#import "TGFriendlyError.h"
#import "TGClient+MessageContent.h"
#import "TGMessageService.h"
#import "TGReactionPickerView.h"
#import "TGMessageActionsSheet.h"
#import "TGTextSelectionOverlay.h"
#import "TGQuotePickerViewController.h"
#import "TGAlertView.h"
#import <MobileCoreServices/MobileCoreServices.h>
#import <MediaPlayer/MediaPlayer.h>
#import <AssetsLibrary/AssetsLibrary.h>
#import "TGLazyFramework.h"
#import "TGAssetPicker.h"
#import "TGImageStaging.h"
#import "TGMediaSendPreviewViewController.h"
#import "TGLiveLocationExpiry.h"
#import <float.h>
#import "TGLiveLocationFix.h"

@implementation TGChatViewController (Contact)

- (void)pickContact {
#ifdef TG_DEMO
	[[[TGAlertView alloc] initWithTitle:TGStr_AccessDenied_Title()
								message:TGStr_AccessDenied_Contacts()
							   delegate:nil
					  cancelButtonTitle:TGStr_Common_OK()
					  otherButtonTitles:nil] show];
#else
	ABPeoplePickerNavigationController *picker =
		[[ABPeoplePickerNavigationController alloc] init];
	picker.peoplePickerDelegate = self;
	picker.displayedProperties = @[ @(kABPersonPhoneProperty) ];
	[self presentViewController:picker animated:YES completion:nil];
#endif
}

- (BOOL)peoplePickerNavigationController:(ABPeoplePickerNavigationController *)picker
	  shouldContinueAfterSelectingPerson:(ABRecordRef)person
								 property:(ABPropertyID)property
							   identifier:(ABMultiValueIdentifier)identifier {
	if (property != kABPersonPhoneProperty) {
		[picker dismissViewControllerAnimated:YES completion:nil];
		return NO;
	}

	NSString *firstName = (__bridge_transfer NSString *)
		ABRecordCopyValue(person, kABPersonFirstNameProperty);
	NSString *lastName = (__bridge_transfer NSString *)
		ABRecordCopyValue(person, kABPersonLastNameProperty);
	if (!firstName.length && !lastName.length)
		firstName = (__bridge_transfer NSString *)ABRecordCopyCompositeName(person);

	ABMultiValueRef phones = ABRecordCopyValue(person, kABPersonPhoneProperty);
	CFIndex index = ABMultiValueGetIndexForIdentifier(phones, identifier);
	NSString *phone = index >= 0
		? (__bridge_transfer NSString *)ABMultiValueCopyValueAtIndex(phones, index)
		: nil;
	if (phones)
		CFRelease(phones);

	NSString *vcard = @"";
	if (person) {
		NSArray *people = @[ (__bridge id)person ];
		CFDataRef vcardData = ABPersonCreateVCardRepresentationWithPeople((__bridge CFArrayRef)people);
		if (vcardData) {
			NSString *vcardText = [[NSString alloc] initWithData:(__bridge NSData *)vcardData
														 encoding:NSUTF8StringEncoding];
			if (vcardText.length)
				vcard = vcardText;
			CFRelease(vcardData);
		}
	}

	[picker dismissViewControllerAnimated:YES completion:nil];
	if (phone.length)
		[TGMessageService sendContactFirstName:firstName
										lastName:lastName
										   phone:phone
										   vcard:vcard
										  userId:0
										  toChat:self.chatId
										 options:[self sendOptionsDictionary]];
	return NO;
}

- (void)peoplePickerNavigationControllerDidCancel:(ABPeoplePickerNavigationController *)picker {
	[picker dismissViewControllerAnimated:YES completion:nil];
}

@end
