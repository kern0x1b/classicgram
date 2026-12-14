#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryViewer : NSObject

@property (nonatomic, assign, readonly) int64_t identifier;
@property (nonatomic, copy, readonly) NSString *name;
@property (nonatomic, copy, readonly) NSString *emoji;
@property (nonatomic, assign, readonly) int32_t date;

+ (instancetype)viewerWithIdentifier:(int64_t)identifier name:(NSString *)name emoji:(NSString *)emoji date:(int32_t)date;

@end

NS_ASSUME_NONNULL_END
