#import <UIKit/UIKit.h>
#import "TGTableAvatarSource.h"

@interface TGTableAvatarLoader : NSObject <TGTableAvatarSource>

@property (nonatomic, copy) void (^photoLoaded)(int64_t userId);
@property (nonatomic, copy) void (^chatPhotoLoaded)(int64_t chatId);

- (UIImage *)avatarForUserId:(int64_t)userId name:(NSString *)name;
- (UIImage *)avatarForChatId:(int64_t)chatId name:(NSString *)name;

@end
