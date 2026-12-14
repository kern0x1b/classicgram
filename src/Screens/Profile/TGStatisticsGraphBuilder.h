#import <Foundation/Foundation.h>

@class TGStatisticsGraphRowModel;
@class TDStatisticalGraph;
@class TDError;

@interface TGStatisticsGraphBuilder : NSObject

+ (NSArray *)rowsForGraphs:(NSArray *)graphs;

+ (void)resolveRows:(NSArray *)rows
		  withLoader:(void (^)(NSString *token, void (^done)(TDStatisticalGraph *graph, TDError *error)))loader
		  completion:(void (^)(void))completion;

+ (void)loadRowsForGraphs:(NSArray *)graphs
				   loader:(void (^)(NSString *token, void (^done)(TDStatisticalGraph *graph, TDError *error)))loader
			   completion:(void (^)(NSArray *rows))completion;

@end
