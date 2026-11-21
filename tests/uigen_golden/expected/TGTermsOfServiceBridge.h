#import <Foundation/Foundation.h>
#import "TGTermsOfServiceContent.h"

@protocol TGTermsOfServiceBridge <NSObject>

- (TGTermsOfServiceContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)canAccept;
- (void)acceptTapped;
- (void)confirmDecline;
- (void)openLink:(NSDictionary *)value;

@end
