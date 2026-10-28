#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NSString *TGStorageNetworkTypeName(NSString * _Nullable type);
NSString *TGStorageNetworkShortName(NSString * _Nullable tdName);
NSDictionary *TGStorageNormalizedAutoDownload(NSDictionary * _Nullable values);
NSDictionary *TGStorageAutoDownloadFromPreset(NSDictionary * _Nullable preset);

NS_ASSUME_NONNULL_END
