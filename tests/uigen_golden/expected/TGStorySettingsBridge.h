#import <Foundation/Foundation.h>
#import "TGStorySettingsContent.h"

@protocol TGStorySettingsBridge <NSObject>

- (TGStorySettingsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)askReactionSource;
- (void)editCloseFriends;
- (void)openExceptions;
- (void)openHiddenPosters;
- (void)setPreloadOnMobile:(BOOL)value completion:(void (^)(BOOL success))completion;
- (void)setPreloadOnWifi:(BOOL)value completion:(void (^)(BOOL success))completion;

@end
