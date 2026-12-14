#import "TGStatisticsGraph.h"

#import "TDLib.h"

@implementation TGStatisticsGraph

+ (instancetype)graphWithKey:(NSString *)key title:(NSString *)title graph:(TDStatisticalGraph *)graph {
	if (!graph)
		return nil;
	TGStatisticsGraph *descriptor = [[TGStatisticsGraph alloc] init];
	descriptor->_key = [key copy] ?: @"";
	descriptor->_title = [title copy] ?: @"";
	descriptor->_graph = graph;
	return descriptor;
}

@end
