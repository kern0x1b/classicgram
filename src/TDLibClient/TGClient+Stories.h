#import "TGClient.h"
#import "TGClient+TDSenders.h"
#import "TGStoryPeriod.h"
#import "TDNetworkType.h"

@class TDError;
@class TGStoryAlbum;
@class TGStoryRow;
@class TGStoryForward;
@class TGStoryHiddenPoster;
@class TGStoryViewer;
@class TGNotificationException;
@class TGStoryGraph;
@class TGStoryPostChat;
@class TDInputStoryArea;
@class TGStatisticsGraph;
@class TGStoryAlbumItem;
@class TGStoryForward;
@class TGStoryItem;
@class TGStoryPeer;
@class TGStoryViewer;
@class TGStoryPostTarget;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGStoryUpdateNotification;

typedef NS_ENUM(NSInteger, TGStoryViewerSortMode) {
	TGStoryViewerSortRecent = 0,
	TGStoryViewerSortReactions,
	TGStoryViewerSortReposts,
};

@interface TGClient (Stories)

#pragma mark - active stories (the tray)

- (void)loadActiveStoriesArchived:(BOOL)archived
							completion:(void (^_Nullable)(TDError *_Nullable error))completion;

#pragma mark - viewing

- (void)markStoryRead:(NSInteger)storyId inChat:(int64_t)chatId;

#pragma mark - interactions

- (void)storyReactionsWithLimit:(NSInteger)limit
					 completion:(void (^ _Nullable)(NSArray<NSString *> *emoji, TDError *_Nullable error))completion;

- (void)viewersOfStory:(NSInteger)storyId
			  sortMode:(TGStoryViewerSortMode)sortMode
				offset:(NSString *)offset
				 limit:(NSInteger)limit
			completion:(void (^ _Nullable)(NSArray<TGStoryViewer *> *viewers, NSString *nextOffset, NSInteger total,
				TDError *_Nullable error))completion;

- (void)viewersOfStory:(NSInteger)storyId
				inChat:(int64_t)chatId
			  sortMode:(TGStoryViewerSortMode)sortMode
				offset:(NSString *)offset
				 limit:(NSInteger)limit
			completion:(void (^ _Nullable)(NSArray<TGStoryViewer *> *viewers, NSString *nextOffset, NSInteger total,
				TDError *_Nullable error))completion;

- (void)replyToStory:(NSInteger)storyId
			  inChat:(int64_t)chatId
				text:(NSString *)text;

- (void)replyToStory:(NSInteger)storyId
			  inChat:(int64_t)chatId
				text:(NSString *)text
		  completion:(nullable void (^)(TDError *_Nullable error))completion;

- (void)publicForwardsOfStory:(NSInteger)storyId
					   inChat:(int64_t)chatId
					   offset:(NSString *)offset
						limit:(NSInteger)limit
				   completion:(void (^ _Nullable)(NSArray<TGStoryForward *> *forwards, NSString *nextOffset,
					   TDError *_Nullable error))completion;

#pragma mark - posting

- (void)canPostStoryAsChat:(int64_t)chatId
				completion:(void (^ _Nullable)(BOOL canPost, NSString *_Nullable reason,
					TDError *_Nullable error))completion;

- (void)chatsToPostStoriesWithCompletion:(void (^ _Nullable)(NSArray<TGStoryPostTarget *> *chats, TDError *_Nullable error))completion;

#pragma mark - area placement helpers

- (nullable TDInputStoryArea *)inputStoryAreaWithKind:(NSString *)kind
											 xPercent:(double)xPercent
											 yPercent:(double)yPercent
										 widthPercent:(double)widthPercent
										heightPercent:(double)heightPercent
											 latitude:(double)latitude
											longitude:(double)longitude
												  url:(NSString *)url
											   chatId:(int64_t)areaChatId
											messageId:(int64_t)areaMessageId
										reactionEmoji:(NSString *)reactionEmoji;

- (void)messageCanBeSharedInStory:(int64_t)messageId
						   inChat:(int64_t)chatId
					   completion:(void (^ _Nullable)(BOOL canShare, TDError *_Nullable error))completion;

- (void)storyLinkAreaCountMaxWithCompletion:(void (^ _Nullable)(NSInteger countMax, TDError *_Nullable error))completion;

- (void)storyReactionAreaCountMaxWithCompletion:(void (^ _Nullable)(NSInteger countMax, TDError *_Nullable error))completion;

- (void)editStory:(NSInteger)storyId
		   inChat:(int64_t)chatId
		  caption:(NSString *)caption;

- (void)editStory:(NSInteger)storyId
		   inChat:(int64_t)chatId
		  caption:(NSString *)caption
	   completion:(nullable void (^)(TDError *_Nullable error))completion;

- (void)editStory:(NSInteger)storyId
		   inChat:(int64_t)chatId
		photoPath:(NSString *)path
		  caption:(NSString *)caption;

- (void)editStory:(NSInteger)storyId
		   inChat:(int64_t)chatId
		photoPath:(NSString *)path
		  caption:(NSString *)caption
	   completion:(nullable void (^)(TDError *_Nullable error))completion;

#pragma mark - privacy

- (void)setStory:(NSInteger)storyId
		 privacy:(TGStoryPrivacy)privacy
		 userIds:(nullable NSArray *)userIds;

- (void)setStory:(NSInteger)storyId
		 privacy:(TGStoryPrivacy)privacy
		 userIds:(nullable NSArray *)userIds
	  completion:(nullable void (^)(TDError *_Nullable error))completion;

- (void)hiddenStoryPostersWithCompletion:(void (^ _Nullable)(NSArray<TGStoryPeer *> *users, TDError *_Nullable error))completion;

- (void)setUser:(int64_t)userId storiesHidden:(BOOL)hidden;

- (void)setUser:(int64_t)userId
	storiesHidden:(BOOL)hidden
	   completion:(nullable void (^)(TDError *_Nullable error))completion;

- (void)setStorySender:(int64_t)senderId
				 isChat:(BOOL)isChat
		  storiesHidden:(BOOL)hidden
			 completion:(nullable void (^)(TDError *_Nullable error))completion;

#pragma mark - archive and profile

- (void)archivedStoriesInChat:(int64_t)chatId
				  fromStoryId:(NSInteger)fromStoryId
						limit:(NSInteger)limit
				   completion:(void (^ _Nullable)(NSArray<TGStoryItem *> *stories, NSInteger total, TDError *_Nullable error))completion;

- (void)profileStoriesInChat:(int64_t)chatId
				 fromStoryId:(NSInteger)fromStoryId
					   limit:(NSInteger)limit
				  completion:(void (^ _Nullable)(NSArray<TGStoryItem *> *stories, NSArray<NSNumber *> *pinnedIds, NSInteger total,
					  TDError *_Nullable error))completion;

- (void)setPinnedStories:(NSArray *)storyIds inChat:(int64_t)chatId;

- (void)setPinnedStories:(NSArray *)storyIds
				   inChat:(int64_t)chatId
			   completion:(nullable void (^)(TDError *_Nullable error))completion;

#pragma mark - albums

- (void)storyAlbumsInChat:(int64_t)chatId completion:(void (^ _Nullable)(NSArray<TGStoryAlbumItem *> *albums, TDError *_Nullable error))completion;
- (void)reorderStoryAlbums:(NSArray *)albumIds inChat:(int64_t)chatId;

- (void)reorderStoryAlbums:(NSArray *)albumIds
					 inChat:(int64_t)chatId
				 completion:(nullable void (^)(TDError *_Nullable error))completion;

- (void)storiesInAlbum:(NSInteger)albumId
				inChat:(int64_t)chatId
				offset:(NSInteger)offset
				 limit:(NSInteger)limit
			completion:(void (^ _Nullable)(NSArray<TGStoryItem *> *stories, NSInteger total, TDError *_Nullable error))completion;

#pragma mark - search and links

- (void)searchStoriesWithTag:(NSString *)tag
				posterChatId:(int64_t)posterChatId
					  offset:(NSString *)offset
					   limit:(NSInteger)limit
				  completion:(void (^ _Nullable)(NSArray<TGStoryItem *> *stories, NSString *nextOffset, NSInteger total,
					  TDError *_Nullable error))completion;

- (void)searchStoriesAtVenueProvider:(NSString *)provider
							 venueId:(NSString *)venueId
							  offset:(NSString *)offset
							   limit:(NSInteger)limit
						  completion:(void (^ _Nullable)(NSArray<TGStoryItem *> *stories, NSString *nextOffset, NSInteger total,
							  TDError *_Nullable error))completion;

- (void)searchStoriesAtCountryCode:(NSString *)countryCode
							 state:(NSString *)state
							  city:(NSString *)city
							street:(NSString *)street
							offset:(NSString *)offset
							 limit:(NSInteger)limit
						completion:(void (^ _Nullable)(NSArray<TGStoryItem *> *stories, NSString *nextOffset, NSInteger total,
							TDError *_Nullable error))completion;

#pragma mark - stealth mode and statistics

- (void)statisticsForStory:(NSInteger)storyId
					inChat:(int64_t)chatId
					isDark:(BOOL)isDark
				completion:(void (^ _Nullable)(NSArray<TGStatisticsGraph *> *graphs, TDError *_Nullable error))completion;

#pragma mark - reporting and notifications

- (void)setChat:(int64_t)chatId storiesMuted:(BOOL)muted;

- (void)setChat:(int64_t)chatId
   storiesMuted:(BOOL)muted
	 completion:(nullable void (^)(TDError *_Nullable error))completion;

- (void)storyNotificationExceptionsWithCompletion:(void (^ _Nullable)(NSArray<TGStoryPeer *> *chats, TDError *_Nullable error))completion;

- (void)setStoryReactionNotificationSource:(NSString *)source;

- (void)setStoryReactionNotificationSource:(NSString *)source
								 completion:(nullable void (^)(TDError *_Nullable error))completion;

- (void)setStoryPreloading:(BOOL)preload
				  onNetwork:(TDNetworkTypeKind)kind
				 completion:(nullable void (^)(TDError *error))completion;

@end

NS_ASSUME_NONNULL_END
