#import <Foundation/Foundation.h>

@class TDMessage;
@class TGStoryItem;

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryForward : NSObject

@property (nonatomic, assign, readonly) NSInteger storyId;
@property (nonatomic, assign, readonly) int64_t chatId;
@property (nonatomic, assign, readonly) NSInteger date;
@property (nonatomic, assign, readonly) BOOL isStory;

+ (instancetype)forwardOfStory:(TGStoryItem *)story;
+ (nullable instancetype)forwardOfMessage:(nullable TDMessage *)message;

@end

NS_ASSUME_NONNULL_END
