#import <Foundation/Foundation.h>

@class TDBackground;
@class TDBackgroundFill;
@class TDBackgroundType;
@class TDThemeSettings;

NS_ASSUME_NONNULL_BEGIN

void TGASApplyFill(NSMutableDictionary *out, TDBackgroundFill * _Nullable fill);
int32_t TGASNormalizedRotationAngle(NSInteger rotation);
NSDictionary * _Nullable TGASBackgroundRow(TDBackground * _Nullable background);
TDBackgroundFill *TGASFillFromRow(NSDictionary * _Nullable row);
TDBackgroundType *TGASBackgroundTypeForKind(NSString * _Nullable kind);
NSDictionary * _Nullable TGASThemeColoursFromSettings(TDThemeSettings * _Nullable settings);

NS_ASSUME_NONNULL_END
