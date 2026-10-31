#import <UIKit/UIKit.h>
#import "TGComplaintAlert.h"
#import "TGStrings.h"
#import "TGAlertView.h"

void TGPrivacyComplain(NSString *message) {
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:nil
				  message:message
				 delegate:nil
		cancelButtonTitle:TGStr_Common_OK()
		otherButtonTitles:nil];
	[alert show];
}
