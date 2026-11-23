#import <Foundation/Foundation.h>
#import "TGFrozenAccountContent.h"

@protocol TGFrozenAccountBridge <NSObject>

- (TGFrozenAccountContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (long long)deletionDate;
- (BOOL)hasAppealLink;
- (void)appealPressed;

@end
