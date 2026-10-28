#import "TGClient.h"

NS_ASSUME_NONNULL_BEGIN

@class TDError;

@interface TGClient (UpgradedGifts)

- (void)upgradedGiftInfoForName:(NSString *)name
					 completion:(void (^ _Nullable)(NSDictionary * _Nullable info, TDError * _Nullable error))completion;

- (void)upgradedGiftValueInfoForName:(NSString *)name
						  completion:(void (^ _Nullable)(NSDictionary * _Nullable value, TDError * _Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
