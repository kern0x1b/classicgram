#import <Foundation/Foundation.h>

@class TDAnimation;

NS_ASSUME_NONNULL_BEGIN

@interface TGGifEntry : NSObject

@property (nonatomic, readonly, strong) TDAnimation *animation;
@property (nonatomic, readonly, assign) int64_t queryId;
@property (nonatomic, readonly, copy, nullable) NSString *resultId;

- (instancetype)initWithAnimation:(TDAnimation *)animation queryId:(int64_t)queryId resultId:(nullable NSString *)resultId;

@end

NS_ASSUME_NONNULL_END
