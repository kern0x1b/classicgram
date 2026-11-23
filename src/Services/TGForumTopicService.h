#import <Foundation/Foundation.h>

@class TDError;

@interface TGForumTopicService : NSObject

+ (void)markForumTopicReadWithChatId:(int64_t)chatId forumTopicId:(int32_t)forumTopicId completion:(nullable void (^)(TDError *_Nullable error))completion;

+ (void)setForumTopicMutedWithChatId:(int64_t)chatId forumTopicId:(int32_t)forumTopicId seconds:(NSInteger)seconds completion:(void (^)(TDError *_Nullable error))completion;

@end

#import "TGForumTopicService+Facade.h"
