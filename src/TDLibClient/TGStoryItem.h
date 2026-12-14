#import <Foundation/Foundation.h>

@class TDStory;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGStoryItemKind) {
	TGStoryItemKindUnsupported,
	TGStoryItemKindPhoto,
	TGStoryItemKindVideo,
	TGStoryItemKindLive,
};

@interface TGStoryItem : NSObject

@property (nonatomic, assign, readonly) NSInteger identifier;
@property (nonatomic, assign, readonly) int64_t chatId;
@property (nonatomic, assign, readonly) NSInteger date;
@property (nonatomic, copy, readonly) NSString *caption;
@property (nonatomic, assign, readonly) TGStoryItemKind kind;
@property (nonatomic, assign, readonly) BOOL canAddToAlbum;

+ (nullable instancetype)itemWithStory:(nullable TDStory *)story;
+ (NSArray<TGStoryItem *> *)itemsWithStories:(nullable NSArray<TDStory *> *)stories;

@end

NS_ASSUME_NONNULL_END
