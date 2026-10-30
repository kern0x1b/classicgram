#import <Foundation/Foundation.h>

@class TDError;
@class TDUser;

@interface TGContactsService : NSObject
+ (void)resolveContactQRCode:(NSString *)payload
				  completion:(void (^)(TDUser *user, BOOL recognizedCode, TDError *error))completion;

+ (NSString *)userStatusDidChangeNotificationName;

+ (NSString *)contactsDidChangeNotificationName;

@end

#import "TGContactsService+Facade.h"
