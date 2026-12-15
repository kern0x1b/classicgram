#import <Foundation/Foundation.h>
#import "TDNetworkType.h"
#import "TGAutoDownloadSettings.h"

@interface TGAutoDownloadPresets : NSObject

+ (TGAutoDownloadPreset)presetForNetwork:(TDNetworkTypeKind)kind;
+ (void)rememberPreset:(TGAutoDownloadPreset)preset forNetwork:(TDNetworkTypeKind)kind;
+ (NSString *)detailForNetwork:(TDNetworkTypeKind)kind;
+ (NSString *)titleForNetwork:(TDNetworkTypeKind)kind;

+ (NSArray *)networkKinds;
+ (NSArray *)networkTypes;
+ (NSArray *)presets;

@end
