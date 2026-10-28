#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDChatNotificationSettings;

@interface TGChatNotificationDraft : NSObject

@property (nonatomic, assign) BOOL useDefaultMuteFor;
@property (nonatomic, assign) int32_t muteFor;
@property (nonatomic, assign) BOOL useDefaultSound;
@property (nonatomic, assign) int64_t soundId;
@property (nonatomic, assign) BOOL useDefaultShowPreview;
@property (nonatomic, assign) BOOL showPreview;
@property (nonatomic, assign) BOOL useDefaultMuteStories;
@property (nonatomic, assign) BOOL muteStories;
@property (nonatomic, assign) BOOL useDefaultStorySound;
@property (nonatomic, assign) int64_t storySoundId;
@property (nonatomic, assign) BOOL useDefaultShowStoryPoster;
@property (nonatomic, assign) BOOL showStoryPoster;
@property (nonatomic, assign) BOOL useDefaultDisablePinnedMessageNotifications;
@property (nonatomic, assign) BOOL disablePinnedMessageNotifications;
@property (nonatomic, assign) BOOL useDefaultDisableMentionNotifications;
@property (nonatomic, assign) BOOL disableMentionNotifications;

@property (nonatomic, readonly) BOOL muted;
@property (nonatomic, readonly) BOOL usesDefaultMuteAndPreview;

+ (nullable instancetype)draftFromSettings:(nullable TDChatNotificationSettings *)settings;
+ (TDChatNotificationSettings *)resetSettings;

- (TDChatNotificationSettings *)settings;

@end

NS_ASSUME_NONNULL_END
