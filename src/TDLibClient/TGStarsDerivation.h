#import <Foundation/Foundation.h>

@class TDGift;
@class TDGiftUpgradePreview;
@class TDReceivedGift;
@class TDUpgradedGift;

NS_ASSUME_NONNULL_BEGIN

long long TGStarsUpgradeStarCountForPreview(TDGiftUpgradePreview *preview);
TDUpgradedGift *_Nullable TGStarsReceivedUpgradedGift(TDReceivedGift *received);
TDGift *_Nullable TGStarsReceivedRegularGift(TDReceivedGift *received);

NS_ASSUME_NONNULL_END
