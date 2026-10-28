#import <Foundation/Foundation.h>

@class TDScopeAutosaveSettings;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGAutosaveCategoryPhoto;
extern NSString *const TGAutosaveCategoryVideo;

NSString *_Nullable TGAutosaveCategoryForKind(NSString *_Nullable kind);

BOOL TGShouldAutosaveFile(TDScopeAutosaveSettings *_Nullable scopeSettings,
		TDScopeAutosaveSettings *_Nullable chatException,
		NSString *category,
		long long fileSize);

NS_ASSUME_NONNULL_END
