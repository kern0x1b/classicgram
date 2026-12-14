#import "TDLib.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGAssetPicker.h"
#import "TGChatService.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient+AiWriting.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatState.h"
#import "TGClient+Groups.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Messages.h"
#import "TGClient+Network.h"
#import "TGClient+Notifications.h"
#import "TGClient+Premium.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Translation.h"
#import "TGClient.h"
#import "TGContactsService.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGForwardChunking.h"
#import "TGForwardPicker.h"
#import "TGFriendlyError.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGImageStaging.h"
#import "TGLazyFramework.h"
#import "TGLiveLocationExpiry.h"
#import "TGLiveLocationFix.h"
#import "TGLocalization.h"
#import "TGMediaSendPreviewViewController.h"
#import "TGMessageActionsSheet.h"
#import "TGMessageMedia.h"
#import "TGMessageModel.h"
#import "TGMessageService.h"
#import "TGNetworkDerivation.h"
#import "TGPopupMenu.h"
#import "TGProfileService.h"
#import "TGQuotePickerViewController.h"
#import "TGReactionPickerView.h"
#import "TGRichText.h"
#import "TGSeenByViewController.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"
#import "TGStickerCatalogService.h"
#import "TGStrings.h"
#import "TGTextSelectionOverlay.h"
#import "TGTheme.h"
#import "TGTranslationLanguageCode.h"
#import "TGTranslationResponseStaleness.h"
#import <AssetsLibrary/AssetsLibrary.h>
#import <MediaPlayer/MediaPlayer.h>
#import <MobileCoreServices/MobileCoreServices.h>
#import <float.h>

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
