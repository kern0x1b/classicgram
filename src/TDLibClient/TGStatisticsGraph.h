#import <Foundation/Foundation.h>

@class TDStatisticalGraph;

NS_ASSUME_NONNULL_BEGIN

@interface TGStatisticsGraph : NSObject

@property (nonatomic, copy, readonly) NSString *key;
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, strong, readonly) TDStatisticalGraph *graph;

+ (nullable instancetype)graphWithKey:(NSString *)key title:(NSString *)title graph:(nullable TDStatisticalGraph *)graph;

@end

NS_ASSUME_NONNULL_END
