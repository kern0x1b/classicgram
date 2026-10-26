#import <Foundation/Foundation.h>

NSArray *TGPasscodeAutoLockOptions(void);
NSString *TGPasscodeAutoLockTitle(NSInteger seconds);
BOOL TGPasscodeTextIsDigits(NSString *text);
NSString *TGPasscodeSetupRefusal(NSString *text, BOOL simple);
