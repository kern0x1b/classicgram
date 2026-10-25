#import <Foundation/Foundation.h>

NSArray *TGPasscodeAutoLockOptions(void);
NSString *TGPasscodeAutoLockTitle(NSInteger seconds);
NSString *TGPasscodeAutoLockPickerTitle(NSInteger seconds, NSInteger current);
BOOL TGPasscodeTextIsDigits(NSString *text);
NSString *TGPasscodeSetupRefusal(NSString *text, BOOL simple);
