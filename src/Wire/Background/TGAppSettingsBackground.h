#import <Foundation/Foundation.h>

@class TDBackground;
@class TDBackgroundFill;

NS_ASSUME_NONNULL_BEGIN

TDBackgroundFill * _Nullable TGASBackgroundFill(TDBackground * _Nullable background);
BOOL TGASFillEnds(TDBackgroundFill * _Nullable fill, int32_t *top, int32_t *bottom, NSInteger *rotation);
BOOL TGASIsBlurred(TDBackground *background);
NSString *TGASBackgroundIdentifier(TDBackground *background);
int32_t TGASNormalizedRotationAngle(NSInteger rotation);

NS_ASSUME_NONNULL_END
