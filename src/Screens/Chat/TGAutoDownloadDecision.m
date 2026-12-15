#import "TGAutoDownloadDecision.h"
#import "TGAutoDownloadDraft.h"
#import "TDAutoDownloadSettings.h"

NSString *const TGAutoDownloadCategoryPhoto = @"photo";
NSString *const TGAutoDownloadCategoryVideo = @"video";
NSString *const TGAutoDownloadCategoryOther = @"other";

NSString *TGAutoDownloadCategoryForKind(TDMessageContentKind kind) {
	if (kind == TDMessageContentKindMessagePhoto)
		return TGAutoDownloadCategoryPhoto;
	if (kind == TDMessageContentKindMessageVideo || kind == TDMessageContentKindMessageVideoNote)
		return TGAutoDownloadCategoryVideo;
	return TGAutoDownloadCategoryOther;
}

static int64_t TGAutoDownloadCapForCategory(TDAutoDownloadSettings *settings, NSString *category) {
	if ([category isEqualToString:TGAutoDownloadCategoryPhoto])
		return settings.maxPhotoFileSize;
	if ([category isEqualToString:TGAutoDownloadCategoryVideo])
		return settings.maxVideoFileSize;
	return settings.maxOtherFileSize;
}

BOOL TGShouldAutoDownloadFile(TDAutoDownloadSettings *settings, NSString *category, long long fileSize) {
	if (!settings)
		return YES;
	if (!settings.isAutoDownloadEnabled)
		return NO;
	long long cap = TGAutoDownloadCapForCategory(settings, category);
	if (cap <= 0)
		return NO;
	if (fileSize > 0 && fileSize > cap)
		return NO;
	return YES;
}

TDAutoDownloadSettings *TGAutoDownloadSettingsMergedForMobile(TDAutoDownloadSettings *mobile, TDAutoDownloadSettings *roaming) {
	if (!mobile)
		return roaming;
	if (!roaming)
		return mobile;
	TGAutoDownloadDraft *merged = [TGAutoDownloadDraft draftFromSettings:mobile];
	merged.isAutoDownloadEnabled = mobile.isAutoDownloadEnabled && roaming.isAutoDownloadEnabled;
	merged.maxPhotoFileSize = MIN(mobile.maxPhotoFileSize, roaming.maxPhotoFileSize);
	merged.maxVideoFileSize = MIN(mobile.maxVideoFileSize, roaming.maxVideoFileSize);
	merged.maxOtherFileSize = MIN(mobile.maxOtherFileSize, roaming.maxOtherFileSize);
	return [merged settings];
}
