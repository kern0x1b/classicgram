#import <UIKit/UIKit.h>
#import <AddressBook/AddressBook.h>

void TGOutwardOpenURL(NSURL *url);
void TGOutwardShare(UIViewController *presenter, NSArray *items);
BOOL TGOutwardPresentSMSComposer(UIViewController *presenter, NSArray *recipients, NSString *body, id delegate);
void TGOutwardPresentContactPicker(UIViewController *presenter, id delegate);
ABAuthorizationStatus TGOutwardContactsAuthorizationStatus(void);
ABAddressBookRef TGOutwardCreateAddressBook(void);
NSError *TGOutwardWebLoadError(void);
UIView *TGSettingsFooterView(CGFloat width);
