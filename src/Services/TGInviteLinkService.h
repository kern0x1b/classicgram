#import <Foundation/Foundation.h>

@interface TGInviteLinkService : NSObject

+ (void)sendInviteLinkText:(NSString *)text
					toChat:(int64_t)chatId
				completion:(void (^)(BOOL ok))completion;

@end

#import "TGInviteLinkService+Facade.h"
