#import <Foundation/Foundation.h>
#import "TGLoginPhoneContent.h"

@protocol TGLoginPhoneBridge <NSObject>

- (TGLoginPhoneContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)cancel;
- (void)countryCodeChanged:(NSString *)value;
- (void)countryPressed;
- (void)next;
- (void)phoneChanged:(NSString *)value;

@end
