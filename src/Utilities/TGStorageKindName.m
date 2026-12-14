#import "TGStorageKindName.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGStorageFileTypeTitle(TDFileTypeKind kind) {
	switch (kind) {
		case TDFileTypeKindFileTypeAnimation:
			return TGStr_Stickers_Gifs();
		case TDFileTypeKindFileTypeAudio:
			return TGStr_Cache_Music();
		case TDFileTypeKindFileTypeDocument:
			return TGStr_StorageManagement_SectionFiles();
		case TDFileTypeKindFileTypeLivePhotoVideo:
		case TDFileTypeKindFileTypeSelfDestructingLivePhotoVideo:
		case TDFileTypeKindFileTypeSelfDestructingVideo:
		case TDFileTypeKindFileTypeVideo:
		case TDFileTypeKindFileTypeVideoStory:
			return TGStr_Cache_Videos();
		case TDFileTypeKindFileTypeNotificationSound:
			return TGStr_Notifications_SoundsSection();
		case TDFileTypeKindFileTypePhoto:
		case TDFileTypeKindFileTypePhotoStory:
		case TDFileTypeKindFileTypeSelfDestructingPhoto:
			return TGStr_Cache_Photos();
		case TDFileTypeKindFileTypeProfilePhoto:
			return TGStr_Cache_ProfilePhotos();
		case TDFileTypeKindFileTypeSecret:
			return TGStr_Cache_SecretMedia();
		case TDFileTypeKindFileTypeSecretThumbnail:
			return TGStr_Cache_SecretThumbnails();
		case TDFileTypeKindFileTypeSelfDestructingVideoNote:
		case TDFileTypeKindFileTypeVideoNote:
			return TGStr_AutoDownloadSettings_VideoMessagesTitle();
		case TDFileTypeKindFileTypeSelfDestructingVoiceNote:
		case TDFileTypeKindFileTypeVoiceNote:
			return TGStr_AutoDownloadSettings_VoiceMessagesTitle();
		case TDFileTypeKindFileTypeSticker:
			return TGStr_StorageManagement_SectionStickers();
		case TDFileTypeKindFileTypeThumbnail:
			return TGStr_Cache_Thumbnails();
		case TDFileTypeKindFileTypeWallpaper:
			return TGStr_Cache_Wallpapers();
		case TDFileTypeKindFileTypeNone:
		case TDFileTypeKindFileTypeSecure:
		case TDFileTypeKindFileTypeUnknown:
		case TDFileTypeKindUnknown:
			return TGStr_Storage_OtherFiles();
	}
}
