#import "TGSettingsErrorAlert.h"

#import "TGAlertView.h"
#import "TGStrings.h"

void TGSettingsShowErrorAlert(NSString *title, NSString *message) {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:title message:message cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil completionBlock:nil];
	[alert show];
}
