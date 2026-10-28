#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDScopeNotificationSettings;

@interface TGScopeNotificationDraft : NSObject

@property (nonatomic, assign) int32_t muteFor;
@property (nonatomic, assign) int64_t soundId;
@property (nonatomic, assign) BOOL showPreview;
@property (nonatomic, assign) BOOL useDefaultMuteStories;
@property (nonatomic, assign) BOOL muteStories;
@property (nonatomic, assign) int64_t storySoundId;
@property (nonatomic, assign) BOOL showStoryPoster;
@property (nonatomic, assign) BOOL disablePinnedMessageNotifications;
@property (nonatomic, assign) BOOL disableMentionNotifications;

@property (nonatomic, readonly) BOOL muted;

+ (nullable instancetype)draftFromSettings:(nullable TDScopeNotificationSettings *)settings;

- (TDScopeNotificationSettings *)settings;

@end

NS_ASSUME_NONNULL_END
