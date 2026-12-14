#import <Foundation/Foundation.h>

@class TDStoryAlbum;

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryAlbumItem : NSObject

@property (nonatomic, assign, readonly) NSInteger identifier;
@property (nonatomic, copy, readonly) NSString *name;

+ (nullable instancetype)itemWithAlbum:(nullable TDStoryAlbum *)album;
+ (instancetype)itemWithIdentifier:(NSInteger)identifier name:(NSString *)name;

@end

NS_ASSUME_NONNULL_END
