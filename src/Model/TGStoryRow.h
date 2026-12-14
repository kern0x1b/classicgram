#import <Foundation/Foundation.h>
#import "TDLib.h"

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryRow : NSObject

@property (nonatomic, readonly, assign) int64_t storyId;
@property (nonatomic, readonly, assign) int64_t chatId;
@property (nonatomic, readonly, assign) int32_t date;
@property (nonatomic, readonly, copy) NSString *caption;
@property (nonatomic, readonly, assign) TDStoryContentKind contentKind;
@property (nonatomic, readonly, assign) BOOL canAddToAlbum;

- (instancetype)initWithStory:(TDStory *)story;
+ (NSArray<TGStoryRow *> *)rowsOfStories:(nullable NSArray<TDStory *> *)stories;

@end

NS_ASSUME_NONNULL_END
