#import <Foundation/Foundation.h>

@class TDChat;
@class TDChatBoostLevelFeatures;
@class TDChatBoostSlot;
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
NSArray *TGChannelsFlattenBoostSlots(NSArray<TDChatBoostSlot *> * _Nullable slots, NSTimeInterval now);
NSDictionary * _Nullable TGChannelsFlattenLevelFeatures(TDChatBoostLevelFeatures * _Nullable level);

NS_ASSUME_NONNULL_END
