#import <Foundation/Foundation.h>
#import "TGClient+Stories.h"

@class TDError;
@class TDStory;
@class TDChatActiveStories;
@class TDInputStoryArea;
@class TDReportStoryResult;
@class TDStoryAlbum;
@class TDReactionType;

@interface TGStoryService : NSObject

+ (void)resolveStoryLink:(NSString *)link completion:(void (^)(int64_t chatId, NSInteger storyId, TDError *_Nullable error))completion;

+ (void)storyForMessageWithChatId:(int64_t)chatId messageId:(int64_t)messageId completion:(void (^)(TDStory *_Nullable story, TDError *_Nullable error))completion;

+ (void)activeStoriesWithChatId:(int64_t)chatId completion:(void (^)(TDChatActiveStories *_Nullable active, TDError *_Nullable error))completion;

+ (void)postPhotoStoryAtPath:(NSString *)path
					  asChat:(int64_t)chatId
					 caption:(NSString *)caption
					 privacy:(TGStoryPrivacy)privacy
					 userIds:(NSArray *)userIds
				activePeriod:(NSInteger)activePeriod
					   areas:(NSArray<TDInputStoryArea *> *_Nullable)areas
				   toProfile:(BOOL)toProfile
					progress:(void (^_Nullable)(float fraction))progress
				  completion:(void (^)(TDStory *_Nullable story, TDError *_Nullable error))completion;

+ (void)postVideoStoryAtPath:(NSString *)path
					duration:(double)duration
					  asChat:(int64_t)chatId
					 caption:(NSString *)caption
					 privacy:(TGStoryPrivacy)privacy
					 userIds:(NSArray *)userIds
				activePeriod:(NSInteger)activePeriod
					   areas:(NSArray<TDInputStoryArea *> *_Nullable)areas
				   toProfile:(BOOL)toProfile
					progress:(void (^_Nullable)(float fraction))progress
				  completion:(void (^)(TDStory *_Nullable story, TDError *_Nullable error))completion;

+ (void)cancelStoryPostsForAccountSwitch;

+ (void)repostStory:(NSInteger)storyId fromChat:(int64_t)fromChatId asChat:(int64_t)chatId caption:(NSString *)caption privacy:(TGStoryPrivacy)privacy completion:(void (^)(TDStory *_Nullable story, TDError *_Nullable error))completion;

+ (void)reportStoryWithStoryPosterChatId:(int64_t)chatId storyId:(NSInteger)storyId optionId:(NSData *)optionId text:(NSString *)text completion:(void (^)(TDReportStoryResult *_Nullable result, TDError *_Nullable error))completion;

+ (void)createStoryAlbumWithChatId:(int64_t)chatId name:(NSString *)name storyIds:(NSArray *)storyIds completion:(void (^)(TDStoryAlbum *_Nullable album, TDError *_Nullable error))completion;

+ (void)setStoryAlbumNameWithChatId:(int64_t)chatId storyAlbumId:(NSInteger)storyAlbumId name:(NSString *)name completion:(void (^)(TDStoryAlbum *_Nullable album, TDError *_Nullable error))completion;

+ (void)addStoryAlbumStoriesWithChatId:(int64_t)chatId storyAlbumId:(NSInteger)storyAlbumId storyIds:(NSArray *)storyIds completion:(void (^)(TDStoryAlbum *_Nullable album, TDError *_Nullable error))completion;

+ (void)removeStoryAlbumStoriesWithChatId:(int64_t)chatId storyAlbumId:(NSInteger)storyAlbumId storyIds:(NSArray *)storyIds completion:(void (^)(TDStoryAlbum *_Nullable album, TDError *_Nullable error))completion;

+ (void)reorderStoryAlbumStoriesWithChatId:(int64_t)chatId storyAlbumId:(NSInteger)storyAlbumId storyIds:(NSArray *)storyIds completion:(void (^)(TDStoryAlbum *_Nullable album, TDError *_Nullable error))completion;

+ (void)reactToStoryWithStoryPosterChatId:(int64_t)chatId storyId:(NSInteger)storyId reactionType:(TDReactionType *_Nullable)reactionType updateRecentReactions:(BOOL)updateRecentReactions completion:(void (^)(TDStory *_Nullable story, TDError *_Nullable error))completion;

+ (void)updateStoryIsPostedToChatPageWithStoryPosterChatId:(int64_t)chatId storyId:(NSInteger)storyId isPostedToChatPage:(BOOL)isPostedToChatPage completion:(void (^)(TDStory *_Nullable story, TDError *_Nullable error))completion;

+ (void)replaceStoryPhotoAndReadWithStoryPosterChatId:(int64_t)chatId storyId:(NSInteger)storyId photoPath:(NSString *)photoPath caption:(NSString *)caption completion:(void (^)(TDStory *_Nullable story, TDError *_Nullable error))completion;

@end

#import "TGStoryService+Facade.h"
