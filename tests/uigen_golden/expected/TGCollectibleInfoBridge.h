#import <Foundation/Foundation.h>
#import "TGCollectibleInfoContent.h"

@protocol TGCollectibleInfoBridge <NSObject>

- (TGCollectibleInfoContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (NSString *)storeName;
- (long long)purchaseDate;
- (NSString *)cryptoText;
- (NSString *)fiatText;
- (BOOL)hasPhoneInfo;
- (BOOL)hasUsernameInfo;
- (BOOL)hasFragmentUrl;
- (void)learnMore;

@end
