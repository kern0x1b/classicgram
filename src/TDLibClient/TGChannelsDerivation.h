#import <Foundation/Foundation.h>

@class TDChat;
@class TDStatisticalGraph;
@class TGStatisticsGraph;

NS_ASSUME_NONNULL_BEGIN

NSDictionary *TGChannelsSimilarChatEntry(TDChat *chat);
NSString *_Nullable TGChannelsGraphJson(TDStatisticalGraph *_Nullable graph);
NSString *_Nullable TGChannelsGraphToken(TDStatisticalGraph *_Nullable graph);
NSString *_Nullable TGChannelsGraphError(TDStatisticalGraph *_Nullable graph);
void TGChannelsAddGraph(NSMutableArray *out, NSString *key, NSString *title, TDStatisticalGraph * _Nullable graph);
NSArray<NSNumber *> *_Nullable TGChannelsPointsFromGraphJson(NSString *json, NSUInteger maxPoints,
	NSNumber *_Nullable *_Nullable firstX, NSNumber *_Nullable *_Nullable lastX);

NS_ASSUME_NONNULL_END
