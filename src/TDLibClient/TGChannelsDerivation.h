#import <Foundation/Foundation.h>

@class TDChat;
@class TDPrepaidGiveaway;
@class TDStatisticalGraph;
@class TDStatisticalValue;
@class TDSupergroup;

NS_ASSUME_NONNULL_BEGIN

NSDictionary *TGChannelsSignatureInfo(TDSupergroup *group);
NSDictionary *TGChannelsSimilarChatEntry(TDChat *chat);
NSDictionary * _Nullable TGChannelsValue(NSString *key, NSString *title, TDStatisticalValue * _Nullable value);
NSDictionary * _Nullable TGChannelsGraph(NSString *key, NSString *title, TDStatisticalGraph * _Nullable graph);
void TGChannelsAddValue(NSMutableArray *out, NSString *key, NSString *title, TDStatisticalValue * _Nullable value);
void TGChannelsAddGraph(NSMutableArray *out, NSString *key, NSString *title, TDStatisticalGraph * _Nullable graph);
NSArray *TGChannelsFlattenPrepaidGiveaways(NSArray<TDPrepaidGiveaway *> * _Nullable giveaways);

NS_ASSUME_NONNULL_END
