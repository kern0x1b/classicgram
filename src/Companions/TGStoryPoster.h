#import <Foundation/Foundation.h>

@class TDChatActiveStories;

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryPoster : NSObject

@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) int64_t order;
@property (nonatomic, copy) NSArray<NSNumber *> *storyIds;

+ (nullable instancetype)posterForChatId:(int64_t)chatId
								   title:(NSString *)title
								  active:(nullable TDChatActiveStories *)active;
+ (instancetype)currentChatPosterWithChatId:(int64_t)chatId
									  title:(NSString *)title
									 storyIds:(NSArray<NSNumber *> *)storyIds;

@end

NS_ASSUME_NONNULL_END
