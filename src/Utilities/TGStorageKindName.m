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
	return TGStorageKindName(TGStorageFileTypeName(kind));
}

NSString *TGStorageKindName(NSString *kind) {
	if ([kind isEqualToString:@"fileTypePhoto"])
		return TGStr_Cache_Photos();
	if ([kind isEqualToString:@"fileTypeVideo"])
		return TGStr_Cache_Videos();
	if ([kind isEqualToString:@"fileTypeVideoNote"])
		return TGStr_AutoDownloadSettings_VideoMessagesTitle();
	if ([kind isEqualToString:@"fileTypeAnimation"])
		return TGStr_Stickers_Gifs();
	if ([kind isEqualToString:@"fileTypeDocument"])
		return TGStr_StorageManagement_SectionFiles();
	if ([kind isEqualToString:@"fileTypeAudio"])
		return TGStr_Cache_Music();
	if ([kind isEqualToString:@"fileTypeVoiceNote"])
		return TGStr_AutoDownloadSettings_VoiceMessagesTitle();
	if ([kind isEqualToString:@"fileTypeSticker"])
		return TGStr_StorageManagement_SectionStickers();
	if ([kind isEqualToString:@"fileTypeProfilePhoto"])
		return TGStr_Cache_ProfilePhotos();
	if ([kind isEqualToString:@"fileTypeThumbnail"])
		return TGStr_Cache_Thumbnails();
	if ([kind isEqualToString:@"fileTypeWallpaper"])
		return TGStr_Cache_Wallpapers();
	if ([kind isEqualToString:@"fileTypeSecret"])
		return TGStr_Cache_SecretMedia();
	if ([kind isEqualToString:@"fileTypeSecretThumbnail"])
		return TGStr_Cache_SecretThumbnails();
	if ([kind isEqualToString:@"fileTypePhotoStory"] ||
		[kind isEqualToString:@"fileTypeSelfDestructingPhoto"])
		return TGStr_Cache_Photos();
	if ([kind isEqualToString:@"fileTypeVideoStory"] ||
		[kind isEqualToString:@"fileTypeLivePhotoVideo"] ||
		[kind isEqualToString:@"fileTypeSelfDestructingVideo"] ||
		[kind isEqualToString:@"fileTypeSelfDestructingLivePhotoVideo"])
		return TGStr_Cache_Videos();
	if ([kind isEqualToString:@"fileTypeSelfDestructingVideoNote"])
		return TGStr_AutoDownloadSettings_VideoMessagesTitle();
	if ([kind isEqualToString:@"fileTypeSelfDestructingVoiceNote"])
		return TGStr_AutoDownloadSettings_VoiceMessagesTitle();
	if ([kind isEqualToString:@"fileTypeNotificationSound"])
		return TGStr_Notifications_SoundsSection();
	if ([kind hasPrefix:@"fileType"])
		return TGStr_Storage_OtherFiles();
	return kind;
}
