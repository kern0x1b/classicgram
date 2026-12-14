#import <Foundation/Foundation.h>
#import "TDLib.h"

NS_ASSUME_NONNULL_BEGIN

@interface TGStoryGraph : NSObject

@property (nonatomic, readonly, copy) NSString *key;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, strong) TDStatisticalGraph *graph;

+ (nullable TGStoryGraph *)graphWithKey:(NSString *)key title:(NSString *)title graph:(nullable TDStatisticalGraph *)graph;

@end

NS_ASSUME_NONNULL_END
