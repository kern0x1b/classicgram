#import <Foundation/Foundation.h>

@class TDChat;
@class TDSupergroup;

NS_ASSUME_NONNULL_BEGIN

NSNumber *TGChannelsNumber(id _Nullable value);
NSString *TGChannelsString(id _Nullable value);
NSArray * _Nullable TGChannelsArray(id _Nullable value);
NSDictionary * _Nullable TGChannelsDict(id _Nullable value);

NSDictionary *TGChannelsSignatureInfo(TDSupergroup *group);
NSDictionary *TGChannelsSimilarChatEntry(TDChat *chat);
NSArray *TGChannelsFlattenPrepaidGiveaways(NSDictionary *result);
NSArray *TGChannelsFlattenBoostSlots(NSDictionary *result, NSTimeInterval now);
NSDictionary * _Nullable TGChannelsFlattenLevelFeatures(id _Nullable level);

NS_ASSUME_NONNULL_END
