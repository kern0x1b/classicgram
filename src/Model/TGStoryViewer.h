#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryViewer : NSObject

@property (nonatomic, readonly, assign) int64_t actorId;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *emoji;
@property (nonatomic, readonly, assign) int32_t date;

- (instancetype)initWithActorId:(int64_t)actorId name:(NSString *)name emoji:(nullable NSString *)emoji date:(int32_t)date;

@end

NS_ASSUME_NONNULL_END
