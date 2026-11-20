#import <Foundation/Foundation.h>
#import "TGStoryPostOptionsContent.h"

@protocol TGStoryPostOptionsBridge <NSObject>

- (TGStoryPostOptionsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)cancelPressed;
- (void)changeCaption:(NSString *)value;
- (void)changeChat;
- (void)changePeriod;
- (void)changePrivacy;
- (void)changePrivacyExceptions;
- (void)changeToProfile:(BOOL)value;
- (void)editAreas;
- (void)postPressed;

@end
