#import "TGStorageClearing.h"
#import "TDFileTypeAnimation.h"
#import "TDFileTypeAudio.h"
#import "TDFileTypeDocument.h"
#import "TDFileTypeLivePhotoVideo.h"
#import "TDFileTypeNone.h"
#import "TDFileTypeNotificationSound.h"
#import "TDFileTypePhoto.h"
#import "TDFileTypePhotoStory.h"
#import "TDFileTypeProfilePhoto.h"
#import "TDFileTypeSecret.h"
#import "TDFileTypeSecretThumbnail.h"
#import "TDFileTypeSecure.h"
#import "TDFileTypeSelfDestructingLivePhotoVideo.h"
#import "TDFileTypeSelfDestructingPhoto.h"
#import "TDFileTypeSelfDestructingVideo.h"
#import "TDFileTypeSelfDestructingVideoNote.h"
#import "TDFileTypeSelfDestructingVoiceNote.h"
#import "TDFileTypeSticker.h"
#import "TDFileTypeThumbnail.h"
#import "TDFileTypeUnknown.h"
#import "TDFileTypeVideo.h"
#import "TDFileTypeVideoNote.h"
#import "TDFileTypeVideoStory.h"
#import "TDFileTypeVoiceNote.h"
#import "TDFileTypeWallpaper.h"
#import "TDStorageStatistics.h"
#import "TDStorageStatisticsByChat.h"
#import "TDStorageStatisticsByFileType.h"
#import "TDError.h"
#import "TGByteFormat.h"
#import "TGDevice.h"
#import "TGFriendlyError.h"
#import "TGStrings.h"

NSString *TGStorageClearResultText(long long freed, TDError *error) {
	if (error)
		return TGFriendlyErrorText(error.message, TGStr_Error_RequestDidNotFinish());
	if (freed > 0)
		return TGStr_ClearCache_Success(TGMediaFormatBytes(freed), [TGDevice modelName] ?: @"device");
	return TGStr_Storage_NothingToClear();
}

TDFileType *TGStorageFileTypeObject(TDFileTypeKind kind) {
	switch (kind) {
		case TDFileTypeKindFileTypeAnimation: return [[TDFileTypeAnimation alloc] init];
		case TDFileTypeKindFileTypeAudio: return [[TDFileTypeAudio alloc] init];
		case TDFileTypeKindFileTypeDocument: return [[TDFileTypeDocument alloc] init];
		case TDFileTypeKindFileTypeLivePhotoVideo: return [[TDFileTypeLivePhotoVideo alloc] init];
		case TDFileTypeKindFileTypeNone: return [[TDFileTypeNone alloc] init];
		case TDFileTypeKindFileTypeNotificationSound: return [[TDFileTypeNotificationSound alloc] init];
		case TDFileTypeKindFileTypePhoto: return [[TDFileTypePhoto alloc] init];
		case TDFileTypeKindFileTypePhotoStory: return [[TDFileTypePhotoStory alloc] init];
		case TDFileTypeKindFileTypeProfilePhoto: return [[TDFileTypeProfilePhoto alloc] init];
		case TDFileTypeKindFileTypeSecret: return [[TDFileTypeSecret alloc] init];
		case TDFileTypeKindFileTypeSecretThumbnail: return [[TDFileTypeSecretThumbnail alloc] init];
		case TDFileTypeKindFileTypeSecure: return [[TDFileTypeSecure alloc] init];
		case TDFileTypeKindFileTypeSelfDestructingLivePhotoVideo: return [[TDFileTypeSelfDestructingLivePhotoVideo alloc] init];
		case TDFileTypeKindFileTypeSelfDestructingPhoto: return [[TDFileTypeSelfDestructingPhoto alloc] init];
		case TDFileTypeKindFileTypeSelfDestructingVideo: return [[TDFileTypeSelfDestructingVideo alloc] init];
		case TDFileTypeKindFileTypeSelfDestructingVideoNote: return [[TDFileTypeSelfDestructingVideoNote alloc] init];
		case TDFileTypeKindFileTypeSelfDestructingVoiceNote: return [[TDFileTypeSelfDestructingVoiceNote alloc] init];
		case TDFileTypeKindFileTypeSticker: return [[TDFileTypeSticker alloc] init];
		case TDFileTypeKindFileTypeThumbnail: return [[TDFileTypeThumbnail alloc] init];
		case TDFileTypeKindFileTypeUnknown: return [[TDFileTypeUnknown alloc] init];
		case TDFileTypeKindFileTypeVideo: return [[TDFileTypeVideo alloc] init];
		case TDFileTypeKindFileTypeVideoNote: return [[TDFileTypeVideoNote alloc] init];
		case TDFileTypeKindFileTypeVideoStory: return [[TDFileTypeVideoStory alloc] init];
		case TDFileTypeKindFileTypeVoiceNote: return [[TDFileTypeVoiceNote alloc] init];
		case TDFileTypeKindFileTypeWallpaper: return [[TDFileTypeWallpaper alloc] init];
		case TDFileTypeKindUnknown: return nil;
	}
	return nil;
}

NSArray *TGStorageUserMediaFileTypes(void) {
	return @[
		TGStorageFileTypeObject(TDFileTypeKindFileTypePhoto),
		TGStorageFileTypeObject(TDFileTypeKindFileTypeVideo),
		TGStorageFileTypeObject(TDFileTypeKindFileTypeDocument),
		TGStorageFileTypeObject(TDFileTypeKindFileTypeAudio),
		TGStorageFileTypeObject(TDFileTypeKindFileTypeVoiceNote),
		TGStorageFileTypeObject(TDFileTypeKindFileTypeVideoNote),
		TGStorageFileTypeObject(TDFileTypeKindFileTypeAnimation),
	];
}

NSArray *TGStorageAllFileTypes(void) {
	return [TGStorageUserMediaFileTypes() arrayByAddingObjectsFromArray:@[
		TGStorageFileTypeObject(TDFileTypeKindFileTypeSticker),
		TGStorageFileTypeObject(TDFileTypeKindFileTypeWallpaper),
		TGStorageFileTypeObject(TDFileTypeKindFileTypeThumbnail),
		TGStorageFileTypeObject(TDFileTypeKindFileTypeProfilePhoto),
	]];
}

long long TGStorageFreedBytes(TDStorageStatistics *statistics) {
	long long freed = 0;
	for (TDStorageStatisticsByChat *chat in statistics.byChat) {
		for (TDStorageStatisticsByFileType *byType in chat.byFileType)
			freed += byType.size;
	}
	return freed;
}
