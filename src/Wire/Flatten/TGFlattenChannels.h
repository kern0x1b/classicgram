#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NSDictionary *TGChBoostSlot(long long currentlyBoostedChatId, long long cooldownUntilDate, NSTimeInterval now);
NSDictionary * _Nullable TGChPointsFromGraphJson(NSString *json, NSUInteger maxPoints);

NS_ASSUME_NONNULL_END
