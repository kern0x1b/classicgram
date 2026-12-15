#import <Foundation/Foundation.h>

@class TDStoryAlbum;

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryAlbum : NSObject

@property (nonatomic, readonly, assign) int64_t albumId;
@property (nonatomic, readonly, copy) NSString *name;

- (instancetype)initWithStoryAlbum:(TDStoryAlbum *)album;
+ (NSArray<TGStoryAlbum *> *)albumsOfStoryAlbums:(nullable NSArray<TDStoryAlbum *> *)albums;

@end

NS_ASSUME_NONNULL_END
