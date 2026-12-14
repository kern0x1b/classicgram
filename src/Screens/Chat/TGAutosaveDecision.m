#import "TGAutosaveDecision.h"
#import "TDScopeAutosaveSettings.h"

NSString *const TGAutosaveCategoryPhoto = @"photo";
NSString *const TGAutosaveCategoryVideo = @"video";

static const long long TGAutosaveDefaultMaxVideoBytes = 10 * 1024 * 1024;

NSString *TGAutosaveCategoryForKind(TDMessageContentKind kind) {
	if (kind == TDMessageContentKindMessagePhoto)
		return TGAutosaveCategoryPhoto;
	if (kind == TDMessageContentKindMessageVideo)
		return TGAutosaveCategoryVideo;
	return nil;
}

BOOL TGShouldAutosaveFile(TDScopeAutosaveSettings *scopeSettings, TDScopeAutosaveSettings *chatException,
		NSString *category, long long fileSize) {
	TDScopeAutosaveSettings *settings = chatException;
	if (!settings)
		settings = scopeSettings;
	if (!settings)
		return NO;
	if ([category isEqualToString:TGAutosaveCategoryPhoto])
		return settings.autosavePhotos;
	if (![category isEqualToString:TGAutosaveCategoryVideo])
		return NO;
	if (!settings.autosaveVideos)
		return NO;
	long long cap = settings.maxVideoFileSize;
	if (cap <= 0)
		cap = TGAutosaveDefaultMaxVideoBytes;
	return fileSize <= 0 || fileSize <= cap;
}
