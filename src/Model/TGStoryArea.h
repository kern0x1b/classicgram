#import <Foundation/Foundation.h>

@class TDStoryArea;
@class TDStoryAreaType;
@class TDAreaPosition;

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryArea : NSObject

@property (nonatomic, readonly, strong) TDStoryAreaType *type;
@property (nonatomic, readonly, strong) TDAreaPosition *position;

- (instancetype)initWithStoryArea:(TDStoryArea *)area;
+ (NSArray<TGStoryArea *> *)areasOfStoryAreas:(nullable NSArray<TDStoryArea *> *)areas;

@end

NS_ASSUME_NONNULL_END
