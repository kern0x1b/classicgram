#import <Foundation/Foundation.h>
#import "TDLib.h"

NS_ASSUME_NONNULL_BEGIN

@class TDAutoDownloadSettings;

extern NSString *const TGAutoDownloadCategoryPhoto;
extern NSString *const TGAutoDownloadCategoryVideo;
extern NSString *const TGAutoDownloadCategoryOther;

NSString *TGAutoDownloadCategoryForKind(TDMessageContentKind kind);

BOOL TGShouldAutoDownloadFile(TDAutoDownloadSettings *_Nullable settings, NSString *category, long long fileSize);

TDAutoDownloadSettings *_Nullable TGAutoDownloadSettingsMergedForMobile(TDAutoDownloadSettings *_Nullable mobile,
		TDAutoDownloadSettings *_Nullable roaming);

NS_ASSUME_NONNULL_END
