#import <Foundation/Foundation.h>

@class TDStatisticalGraph;

@interface TGStatisticsGraphRowModel : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSArray *points;
@property (nonatomic, copy) NSString *leftDate;
@property (nonatomic, copy) NSString *rightDate;
@property (nonatomic, assign) BOOL isTitle;
@property (nonatomic, assign) BOOL isChart;
@property (nonatomic, assign) BOOL isError;
@property (nonatomic, copy) NSString *token;
@property (nonatomic, strong) TDStatisticalGraph *graph;

@end
