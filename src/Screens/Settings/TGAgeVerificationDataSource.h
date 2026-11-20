#import <Foundation/Foundation.h>
#import "TGAgeVerificationBridge.h"

@interface TGAgeVerificationDataSource : NSObject <TGAgeVerificationBridge>

@property (nonatomic, copy) NSString *botUsername;
@property (nonatomic, assign) NSInteger minAge;
@property (nonatomic, copy) void (^onVerify)(NSString *username);

@end
