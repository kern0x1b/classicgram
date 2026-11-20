#import <Foundation/Foundation.h>

@class TDUser;

NSString *TGPrivacyContactName(TDUser *contact);
BOOL TGPrivacyContactChosen(TDUser *contact, NSArray *chosen);
