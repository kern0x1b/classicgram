#import <Foundation/Foundation.h>
#import "TGEditProfileContent.h"

@protocol TGEditProfileBridge <NSObject>

- (TGEditProfileContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)checkTypedUsername;
- (void)save;
- (void)setBio:(NSString *)value;
- (void)setFirstName:(NSString *)value;
- (void)setLastName:(NSString *)value;
- (void)setUsername:(NSString *)value;

@end
