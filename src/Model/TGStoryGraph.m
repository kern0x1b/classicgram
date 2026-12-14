#import "TGStoryGraph.h"

@implementation TGStoryGraph

- (instancetype)initWithKey:(NSString *)key title:(NSString *)title graph:(TDStatisticalGraph *)graph {
	self = [super init];
	if (self) {
		_key = key;
		_title = title;
		_graph = graph;
	}
	return self;
}

+ (TGStoryGraph *)graphWithKey:(NSString *)key title:(NSString *)title graph:(TDStatisticalGraph *)graph {
	if (graph.kind != TDStatisticalGraphKindStatisticalGraphData && graph.kind != TDStatisticalGraphKindStatisticalGraphAsync)
		return nil;
	return [[TGStoryGraph alloc] initWithKey:key title:title graph:graph];
}

@end
