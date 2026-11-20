#import <Foundation/Foundation.h>
#import "TGStoryPostOptionsContent.h"

@protocol TGStoryPostOptionsBridge <NSObject>

- (TGStoryPostOptionsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)cancelPressed;
- (void)changeChat;
- (void)changePeriod;
- (void)changePrivacy;
- (void)changePrivacyExceptions;
- (void)editAreas;
- (void)postPressed;
- (void)setCaption:(NSString *)value;
- (void)setToProfile:(BOOL)value;

@end
