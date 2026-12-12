#import <Foundation/Foundation.h>

@class TGStatisticsGraphRowModel;
@class TDStatisticalGraph;
@class TDError;

// Turns the graphs of a statistics response into rows, and loads the graphs that are fetched by token.
@interface TGStatisticsGraphBuilder : NSObject

+ (NSArray *)rowsForGraphs:(NSArray *)graphs;

// Fetches each token graph with `loader`, updates its row, and calls `completion` once all have resolved.
+ (void)resolveRows:(NSArray *)rows
		  withLoader:(void (^)(NSString *token, void (^done)(TDStatisticalGraph *graph, TDError *error)))loader
		  completion:(void (^)(void))completion;

@end
