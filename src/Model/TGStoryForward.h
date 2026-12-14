#import <Foundation/Foundation.h>
#import "TDLib.h"

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryForward : NSObject

@property (nonatomic, readonly, assign) int64_t chatId;
@property (nonatomic, readonly, assign) int32_t date;
@property (nonatomic, readonly, assign) int64_t storyId;
@property (nonatomic, readonly, assign) BOOL isStory;

- (instancetype)initWithPublicForward:(TDPublicForward *)forward;
+ (NSArray<TGStoryForward *> *)forwardsOfPublicForwards:(nullable NSArray<TDPublicForward *> *)forwards;

@end

NS_ASSUME_NONNULL_END
