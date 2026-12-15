#import <Foundation/Foundation.h>

@interface TGLoginPhoneFormat : NSObject

+ (NSString *)formatNationalNumber:(NSString *)nationalDigits dialDigits:(NSString *)dialDigits;

@end
