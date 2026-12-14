#import <UIKit/UIKit.h>

@interface TGTableAvatarLoader : NSObject

+ (instancetype)shared;

- (UIImage *)avatarForUserId:(int64_t)userId name:(NSString *)name;
- (UIImage *)avatarForChatId:(int64_t)chatId name:(NSString *)name;
- (BOOL)imageIsPlaceholderForUserId:(int64_t)userId;
- (BOOL)imageIsPlaceholderForChatId:(int64_t)chatId;

@end
