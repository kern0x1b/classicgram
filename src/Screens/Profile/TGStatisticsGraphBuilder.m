#import "TGStatisticsGraphBuilder.h"
#import "TGStatisticsGraphRowModel.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGChannelsDerivation.h"
#import "TGDateUtils.h"
#import "TGProfileStyle.h"
#import "TGStrings.h"

@implementation TGStatisticsGraphBuilder

+ (NSArray *)rowsForGraphs:(NSArray *)graphs {
	NSMutableArray *rows = [NSMutableArray array];
	NSUInteger index = 0;
	for (NSDictionary *descriptor in graphs) {
		if (![descriptor isKindOfClass:[NSDictionary class]])
			continue;
		NSString *key = [descriptor[@"key"] isKindOfClass:[NSString class]] ? descriptor[@"key"] : [NSString stringWithFormat:@"graph%lu", (unsigned long)index];
		index++;

		TGStatisticsGraphRowModel *title = [[TGStatisticsGraphRowModel alloc] init];
		title.identifier = [key stringByAppendingString:@".title"];
		title.title = TGProfileText(descriptor[@"title"]) ?: @"";
		title.isTitle = YES;
		[rows addObject:title];

		TGStatisticsGraphRowModel *body = [[TGStatisticsGraphRowModel alloc] init];
		body.identifier = [key stringByAppendingString:@".body"];
		body.graph = descriptor[@"graph"];
		[self resolveBody:body];
		[rows addObject:body];
	}
	return rows;
}

+ (void)resolveBody:(TGStatisticsGraphRowModel *)body {
	NSString *error = TGProfileText(TGChannelsGraphError(body.graph));
	if (error) {
		[self applyError:error toRow:body];
		return;
	}
	NSString *json = TGProfileText(TGChannelsGraphJson(body.graph));
	if (json) {
		[self applyJson:json toRow:body];
		return;
	}
	NSString *token = TGProfileText(TGChannelsGraphToken(body.graph));
	if (!token.length) {
		[self applyError:TGStr_Stats_Graph_LoadFailed() toRow:body];
		return;
	}
	body.token = token;
	body.isChart = YES;
	body.points = @[];
}

+ (void)applyJson:(NSString *)json toRow:(TGStatisticsGraphRowModel *)row {
	NSNumber *firstX = nil;
	NSNumber *lastX = nil;
	NSArray *points = TGChannelsPointsFromGraphJson(json, 30, &firstX, &lastX);
	if (!points.count) {
		[self applyError:TGStr_Stats_Graph_LoadFailed() toRow:row];
		return;
	}
	row.token = nil;
	row.isError = NO;
	row.isChart = YES;
	row.points = points;
	row.leftDate = firstX ? [self dayTextFor:firstX] : @"";
	row.rightDate = lastX ? [self dayTextFor:lastX] : @"";
}

+ (void)applyError:(NSString *)error toRow:(TGStatisticsGraphRowModel *)row {
	row.token = nil;
	row.isChart = NO;
	row.isError = YES;
	row.points = @[];
	row.title = TGStr_Stats_Graph_CouldNotLoad(error);
}

+ (NSString *)dayTextFor:(NSNumber *)milliseconds {
	return [TGDateUtils stringForDayOfMonth:(int)([milliseconds doubleValue] / 1000.0) dayOfMonth:NULL];
}

+ (void)resolveRows:(NSArray *)rows
		  withLoader:(void (^)(NSString *token, void (^done)(TDStatisticalGraph *graph, TDError *error)))loader
		  completion:(void (^)(void))completion {
	NSMutableArray *pending = [NSMutableArray array];
	for (TGStatisticsGraphRowModel *row in rows) {
		if (row.token.length)
			[pending addObject:row];
	}
	if (!pending.count) {
		if (completion)
			completion();
		return;
	}
	__block NSUInteger remaining = pending.count;
	for (TGStatisticsGraphRowModel *row in pending) {
		loader(row.token, ^(TDStatisticalGraph *loaded, TDError *error) {
			NSString *loadedJson = TGProfileText(TGChannelsGraphJson(loaded));
			NSString *loadedError = error ? TGProfileText(error.message) : TGProfileText(TGChannelsGraphError(loaded));
			if (loadedJson)
				[self applyJson:loadedJson toRow:row];
			else
				[self applyError:(loadedError ?: TGStr_Stats_Graph_LoadFailed()) toRow:row];
			remaining--;
			if (remaining == 0 && completion)
				completion();
		});
	}
}

+ (void)loadRowsForGraphs:(NSArray *)graphs
				   loader:(void (^)(NSString *token, void (^done)(TDStatisticalGraph *graph, TDError *error)))loader
			   completion:(void (^)(NSArray *rows))completion {
	NSArray *rows = [self rowsForGraphs:graphs];
	[self resolveRows:rows
		   withLoader:loader
		   completion:^{
			   completion(rows);
		   }];
}

@end
