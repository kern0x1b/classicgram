#import <Foundation/Foundation.h>
#import "TDLib.h"

@class TDScopeAutosaveSettings;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGAutosaveCategoryPhoto;
extern NSString *const TGAutosaveCategoryVideo;

NSString *_Nullable TGAutosaveCategoryForKind(TDMessageContentKind kind);

BOOL TGShouldAutosaveFile(TDScopeAutosaveSettings *_Nullable scopeSettings,
		TDScopeAutosaveSettings *_Nullable chatException,
		NSString *category,
		long long fileSize);

NS_ASSUME_NONNULL_END
