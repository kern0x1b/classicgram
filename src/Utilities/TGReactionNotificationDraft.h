#import <Foundation/Foundation.h>
#import "TDReactionNotificationSource.h"

NS_ASSUME_NONNULL_BEGIN

@class TDReactionNotificationSettings;

@interface TGReactionNotificationDraft : NSObject

@property (nonatomic, assign) TDReactionNotificationSourceKind messageSource;
@property (nonatomic, assign) TDReactionNotificationSourceKind storySource;
@property (nonatomic, assign) TDReactionNotificationSourceKind pollVoteSource;
@property (nonatomic, assign) int64_t soundId;
@property (nonatomic, assign) BOOL showPreview;

+ (instancetype)initialState;

+ (nullable instancetype)draftFromSettings:(nullable TDReactionNotificationSettings *)settings;

+ (nullable NSString *)nameForSourceKind:(TDReactionNotificationSourceKind)kind;

+ (TDReactionNotificationSourceKind)sourceKindForName:(nullable NSString *)name;

- (TDReactionNotificationSettings *)settings;

@end

NS_ASSUME_NONNULL_END
