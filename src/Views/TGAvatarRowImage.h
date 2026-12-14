#import <Foundation/Foundation.h>
#import "TGTableRowImageSource.h"

@interface TGAvatarRowImage : NSObject <TGTableRowImageSource>

+ (instancetype)userAvatarWithUserId:(int64_t)userId;
+ (instancetype)chatAvatarWithChatId:(int64_t)chatId;

@end
