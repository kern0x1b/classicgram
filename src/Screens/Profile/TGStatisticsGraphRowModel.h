#import <Foundation/Foundation.h>

@class TDStatisticalGraph;

// One row of a statistics screen: a graph's title, its chart, or the error that replaces the chart.
@interface TGStatisticsGraphRowModel : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSArray *points;
@property (nonatomic, copy) NSString *leftDate;
@property (nonatomic, copy) NSString *rightDate;
@property (nonatomic, assign) BOOL isTitle;
@property (nonatomic, assign) BOOL isChart;
@property (nonatomic, assign) BOOL isError;
// A graph whose data is still on the server: its token is fetched after the screen is built.
@property (nonatomic, copy) NSString *token;
@property (nonatomic, strong) TDStatisticalGraph *graph;

@end
