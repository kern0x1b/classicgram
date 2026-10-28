#import "TGAutoDownloadDraft.h"
#import "TDAutoDownloadSettings.h"

@implementation TGAutoDownloadDraft

+ (instancetype)draftFromSettings:(TDAutoDownloadSettings *)settings {
	if (!settings)
		return nil;
	TGAutoDownloadDraft *draft = [[TGAutoDownloadDraft alloc] init];
	draft.isAutoDownloadEnabled = settings.isAutoDownloadEnabled;
	draft.maxPhotoFileSize = settings.maxPhotoFileSize;
	draft.maxVideoFileSize = settings.maxVideoFileSize;
	draft.maxOtherFileSize = settings.maxOtherFileSize;
	draft.videoUploadBitrate = settings.videoUploadBitrate;
	draft.preloadLargeVideos = settings.preloadLargeVideos;
	draft.preloadNextAudio = settings.preloadNextAudio;
	draft.preloadStories = settings.preloadStories;
	draft.useLessDataForCalls = settings.useLessDataForCalls;
	return draft;
}

- (TDAutoDownloadSettings *)settings {
	return [[TDAutoDownloadSettings alloc] initWithIsAutoDownloadEnabled:self.isAutoDownloadEnabled
		maxPhotoFileSize:self.maxPhotoFileSize
		maxVideoFileSize:self.maxVideoFileSize
		maxOtherFileSize:self.maxOtherFileSize
		videoUploadBitrate:self.videoUploadBitrate
		preloadLargeVideos:self.preloadLargeVideos
		preloadNextAudio:self.preloadNextAudio
		preloadStories:self.preloadStories
		useLessDataForCalls:self.useLessDataForCalls];
}

@end
