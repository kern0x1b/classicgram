#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDAutoDownloadSettings;

@interface TGAutoDownloadDraft : NSObject

@property (nonatomic, assign) BOOL isAutoDownloadEnabled;
@property (nonatomic, assign) int32_t maxPhotoFileSize;
@property (nonatomic, assign) int64_t maxVideoFileSize;
@property (nonatomic, assign) int64_t maxOtherFileSize;
@property (nonatomic, assign) int32_t videoUploadBitrate;
@property (nonatomic, assign) BOOL preloadLargeVideos;
@property (nonatomic, assign) BOOL preloadNextAudio;
@property (nonatomic, assign) BOOL preloadStories;
@property (nonatomic, assign) BOOL useLessDataForCalls;

+ (nullable instancetype)draftFromSettings:(nullable TDAutoDownloadSettings *)settings;

- (TDAutoDownloadSettings *)settings;

@end

NS_ASSUME_NONNULL_END
