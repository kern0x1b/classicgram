#import <UIKit/UIKit.h>

@interface TGTableAvatarLoader : NSObject

@property (nonatomic, copy) void (^photoLoaded)(int64_t userId);

- (UIImage *)avatarForUserId:(int64_t)userId name:(NSString *)name;

@end
