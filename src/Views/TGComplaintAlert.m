#import <UIKit/UIKit.h>
#import "TGComplaintAlert.h"
#import "TGStrings.h"

void TGPrivacyComplain(NSString *message) {
	UIAlertView *alert = [[UIAlertView alloc]
			initWithTitle:nil
				  message:message
				 delegate:nil
		cancelButtonTitle:TGStr_Common_OK()
		otherButtonTitles:nil];
	[alert show];
}
