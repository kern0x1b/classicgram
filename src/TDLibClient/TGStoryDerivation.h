#import <Foundation/Foundation.h>

@class TDInputStoryArea;
@class TDInputStoryContent;
@class TDMessageSender;
@class TDStatisticalGraph;
@class TDStoryList;
@class TDStoryPrivacySettings;

NS_ASSUME_NONNULL_BEGIN

TDStoryList *TGStoryListFor(BOOL archived);
TDMessageSender *TGStorySenderFor(BOOL isChat, int64_t senderId);
TDStoryPrivacySettings *TGStoryPrivacySettingsFor(NSString *_Nullable privacy, NSArray *_Nullable userIds);
TDInputStoryContent *TGStoryPhotoInputContent(NSString *_Nullable path);
TDInputStoryContent *TGStoryVideoInputContent(NSString *_Nullable path, double duration);
TDInputStoryContent *_Nullable TGStoryRepostInputContent(NSDictionary *_Nullable flattenedStory);
TDInputStoryArea *_Nullable TGStoryInputArea(NSString *_Nullable kind,
	double xPercent, double yPercent, double widthPercent, double heightPercent,
	double latitude, double longitude, NSString *_Nullable url,
	int64_t chatId, int64_t messageId, NSString *_Nullable reactionEmoji);
NSDictionary *_Nullable TGStoryGraphEntry(NSString *key, NSString *title, TDStatisticalGraph *_Nullable graph);

NS_ASSUME_NONNULL_END
