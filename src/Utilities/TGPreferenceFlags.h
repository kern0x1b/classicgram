#import <Foundation/Foundation.h>

extern NSString *const TGPreferenceChatListLayoutChangedNotification;

@interface TGPreferenceFlags : NSObject

+ (BOOL)storiesEnabled;
+ (void)setStoriesEnabled:(BOOL)enabled;

+ (NSArray *)chatListLayouts;
+ (NSArray *)chatListLayoutTitles;
+ (NSString *)chatListLayout;
+ (NSString *)chatListLayoutTitle;
+ (BOOL)chatListShowsFolderChooser;
+ (void)setChatListLayout:(NSString *)layout;

+ (float)voicePlaybackRate;
+ (void)setVoicePlaybackRate:(float)rate;

@end
