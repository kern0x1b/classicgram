#import <Foundation/Foundation.h>

@class TGStatisticsGraphRowModel;
@class TDStatisticalGraph;
@class TDError;

@interface TGStatisticsGraphBuilder : NSObject

+ (NSArray *)rowsForGraphs:(NSArray *)graphs;

+ (void)resolveRows:(NSArray *)rows
		  withLoader:(void (^)(NSString *token, void (^done)(TDStatisticalGraph *graph, TDError *error)))loader
		  completion:(void (^)(void))completion;

@end
