#import "TGStorageKindName.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGStorageFileTypeName(TDFileTypeKind kind) {
	switch (kind) {
		case TDFileTypeKindFileTypeAnimation: return @"fileTypeAnimation";
		case TDFileTypeKindFileTypeAudio: return @"fileTypeAudio";
		case TDFileTypeKindFileTypeDocument: return @"fileTypeDocument";
		case TDFileTypeKindFileTypeLivePhotoVideo: return @"fileTypeLivePhotoVideo";
		case TDFileTypeKindFileTypeNone: return @"fileTypeNone";
		case TDFileTypeKindFileTypeNotificationSound: return @"fileTypeNotificationSound";
		case TDFileTypeKindFileTypePhoto: return @"fileTypePhoto";
		case TDFileTypeKindFileTypePhotoStory: return @"fileTypePhotoStory";
		case TDFileTypeKindFileTypeProfilePhoto: return @"fileTypeProfilePhoto";
		case TDFileTypeKindFileTypeSecret: return @"fileTypeSecret";
		case TDFileTypeKindFileTypeSecretThumbnail: return @"fileTypeSecretThumbnail";
		case TDFileTypeKindFileTypeSecure: return @"fileTypeSecure";
		case TDFileTypeKindFileTypeSelfDestructingLivePhotoVideo: return @"fileTypeSelfDestructingLivePhotoVideo";
		case TDFileTypeKindFileTypeSelfDestructingPhoto: return @"fileTypeSelfDestructingPhoto";
		case TDFileTypeKindFileTypeSelfDestructingVideo: return @"fileTypeSelfDestructingVideo";
		case TDFileTypeKindFileTypeSelfDestructingVideoNote: return @"fileTypeSelfDestructingVideoNote";
		case TDFileTypeKindFileTypeSelfDestructingVoiceNote: return @"fileTypeSelfDestructingVoiceNote";
		case TDFileTypeKindFileTypeSticker: return @"fileTypeSticker";
		case TDFileTypeKindFileTypeThumbnail: return @"fileTypeThumbnail";
		case TDFileTypeKindFileTypeVideo: return @"fileTypeVideo";
		case TDFileTypeKindFileTypeVideoNote: return @"fileTypeVideoNote";
		case TDFileTypeKindFileTypeVideoStory: return @"fileTypeVideoStory";
		case TDFileTypeKindFileTypeVoiceNote: return @"fileTypeVoiceNote";
		case TDFileTypeKindFileTypeWallpaper: return @"fileTypeWallpaper";
		case TDFileTypeKindFileTypeUnknown:
		case TDFileTypeKindUnknown:
			return @"fileTypeUnknown";
	}
	return @"fileTypeUnknown";
}

NSString *TGStorageFileTypeTitle(TDFileTypeKind kind) {
	switch (kind) {
		case TDFileTypeKindFileTypePhoto:
		case TDFileTypeKindFileTypePhotoStory:
		case TDFileTypeKindFileTypeSelfDestructingPhoto:
			return TGStr_Cache_Photos();
		case TDFileTypeKindFileTypeVideo:
		case TDFileTypeKindFileTypeVideoStory:
		case TDFileTypeKindFileTypeLivePhotoVideo:
		case TDFileTypeKindFileTypeSelfDestructingVideo:
		case TDFileTypeKindFileTypeSelfDestructingLivePhotoVideo:
			return TGStr_Cache_Videos();
		case TDFileTypeKindFileTypeVideoNote:
		case TDFileTypeKindFileTypeSelfDestructingVideoNote:
			return TGStr_AutoDownloadSettings_VideoMessagesTitle();
		case TDFileTypeKindFileTypeAnimation:
			return TGStr_Stickers_Gifs();
		case TDFileTypeKindFileTypeDocument:
			return TGStr_StorageManagement_SectionFiles();
		case TDFileTypeKindFileTypeAudio:
			return TGStr_Cache_Music();
		case TDFileTypeKindFileTypeVoiceNote:
		case TDFileTypeKindFileTypeSelfDestructingVoiceNote:
			return TGStr_AutoDownloadSettings_VoiceMessagesTitle();
		case TDFileTypeKindFileTypeSticker:
			return TGStr_StorageManagement_SectionStickers();
		case TDFileTypeKindFileTypeProfilePhoto:
			return TGStr_Cache_ProfilePhotos();
		case TDFileTypeKindFileTypeThumbnail:
			return TGStr_Cache_Thumbnails();
		case TDFileTypeKindFileTypeWallpaper:
			return TGStr_Cache_Wallpapers();
		case TDFileTypeKindFileTypeSecret:
			return TGStr_Cache_SecretMedia();
		case TDFileTypeKindFileTypeSecretThumbnail:
			return TGStr_Cache_SecretThumbnails();
		case TDFileTypeKindFileTypeNotificationSound:
			return TGStr_Notifications_SoundsSection();
		case TDFileTypeKindFileTypeNone:
		case TDFileTypeKindFileTypeSecure:
		case TDFileTypeKindFileTypeUnknown:
		case TDFileTypeKindUnknown:
			return TGStr_Storage_OtherFiles();
	}
	return TGStr_Storage_OtherFiles();
}
