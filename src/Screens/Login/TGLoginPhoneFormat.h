#import <Foundation/Foundation.h>

// Formats the national part of a phone number for the login phone step, as the
// country's convention groups it. Uses the phone format data when it has the
// country, and falls back to the built-in groups for the US and Russia.
@interface TGLoginPhoneFormat : NSObject

+ (NSString *)formatNationalNumber:(NSString *)nationalDigits dialDigits:(NSString *)dialDigits;

@end
