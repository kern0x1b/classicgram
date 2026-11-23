#import <Foundation/Foundation.h>
#import "TGDirectMessagesSettingsContent.h"

@protocol TGDirectMessagesSettingsBridge <NSObject>

- (TGDirectMessagesSettingsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)openTopics;
- (void)setEnabled:(BOOL)value;
- (void)setStarCount:(NSString *)value completion:(void (^)(BOOL success))completion;

@end
