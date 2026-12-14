#import <Foundation/Foundation.h>

#import "TGStoryAudience.h"

@class TDChatActiveStories;
@class TDInputStoryArea;
@class TDInputStoryContent;
@class TDMessageSender;
@class TDStatisticalGraph;
@class TDStoryList;
@class TDStoryPrivacySettings;
@class TDStory;
@class TDStoryAlbum;
@class TDStoryArea;
@class TDStoryVideo;
@class TDReactionType;

NS_ASSUME_NONNULL_BEGIN

TDStoryList *TGStoryListFor(BOOL archived);
TDMessageSender *TGStorySenderFor(BOOL isChat, int64_t senderId);
TDStoryPrivacySettings *TGStoryPrivacySettingsFor(TGStoryPrivacy privacy, NSArray *_Nullable userIds);
TDInputStoryContent *TGStoryPhotoInputContent(NSString *_Nullable path);
TDInputStoryContent *TGStoryVideoInputContent(NSString *_Nullable path, double duration);
TDInputStoryContent *_Nullable TGStoryRepostInputContent(TDStory *_Nullable source);
TDInputStoryArea *_Nullable TGStoryInputArea(NSString *_Nullable kind,
	double xPercent, double yPercent, double widthPercent, double heightPercent,
	double latitude, double longitude, NSString *_Nullable url,
	int64_t chatId, int64_t messageId, NSString *_Nullable reactionEmoji);
NSDictionary *_Nullable TGStoryGraphEntry(NSString *key, NSString *title, TDStatisticalGraph *_Nullable graph);
NSDictionary *_Nullable TGStoryPresentation(TDStory *_Nullable story);
NSDictionary *TGStoryAreaPresentation(TDStoryArea *_Nullable area);
BOOL TGStoryIsVideo(TDStory *_Nullable story);
TDStoryVideo *_Nullable TGStoryVideoOf(TDStory *_Nullable story);
NSNumber *_Nullable TGStoryPhotoFileIdOf(TDStory *_Nullable story);
NSNumber *_Nullable TGStoryVideoFileIdOf(TDStory *_Nullable story);
NSArray *TGStoryPrivacySelectedUserIdsOf(TDStory *_Nullable story);
NSArray *TGStoryPrivacyExceptUserIdsOf(TDStory *_Nullable story);
NSArray *TGStoriesPresentation(NSArray<TDStory *> *stories);
NSDictionary *_Nullable TGStoryAlbumPresentation(TDStoryAlbum *_Nullable album);
int64_t TGStorySenderIdOf(TDMessageSender *_Nullable sender);
NSString *TGStoryReactionEmojiOf(TDReactionType *_Nullable type);
NSString *TGStoryErrorText(NSString *_Nullable message);
NSString *TGStoryLimitReason(NSString *_Nullable type);
BOOL TGStoryActiveHasUnread(TDChatActiveStories *active);
BOOL TGStoryActiveIsArchived(TDChatActiveStories *active);

NS_ASSUME_NONNULL_END
