#import "TGLinkPreviewPresentation.h"
#import "TDLib.h"

static NSNumber *TGLinkPreviewFileIdOfFile(TDFile *file) {
	if (!file)
		return nil;
	return @(file.identifier);
}

static NSNumber *TGLinkPreviewFileIdOfPhoto(TDPhoto *photo) {
	TDPhotoSize *largest = nil;
	int64_t largestArea = -1;
	for (TDPhotoSize *size in photo.sizes) {
		int64_t area = (int64_t)size.width * (int64_t)size.height;
		if (area > largestArea) {
			largestArea = area;
			largest = size;
		}
	}
	return TGLinkPreviewFileIdOfFile(largest.photo);
}

static NSNumber *TGLinkPreviewFileIdOfThumbnail(TDThumbnail *thumbnail) {
	return TGLinkPreviewFileIdOfFile(thumbnail.file);
}

static NSNumber *TGLinkPreviewPhotoFileIdOfType(TDLinkPreviewType *type) {
	switch (type.kind) {
		case TDLinkPreviewTypeKindLinkPreviewTypeArticle:
			return TGLinkPreviewFileIdOfPhoto(((TDLinkPreviewTypeArticle *)type).photo);
		case TDLinkPreviewTypeKindLinkPreviewTypeApp:
			return TGLinkPreviewFileIdOfPhoto(((TDLinkPreviewTypeApp *)type).photo);
		case TDLinkPreviewTypeKindLinkPreviewTypePhoto:
			return TGLinkPreviewFileIdOfPhoto(((TDLinkPreviewTypePhoto *)type).photo);
		case TDLinkPreviewTypeKindLinkPreviewTypeWebApp:
			return TGLinkPreviewFileIdOfPhoto(((TDLinkPreviewTypeWebApp *)type).photo);
		case TDLinkPreviewTypeKindLinkPreviewTypeAnimation:
			return TGLinkPreviewFileIdOfThumbnail(((TDLinkPreviewTypeAnimation *)type).animation.thumbnail);
		case TDLinkPreviewTypeKindLinkPreviewTypeVideo: {
			TDLinkPreviewTypeVideo *videoType = (TDLinkPreviewTypeVideo *)type;
			NSNumber *cover = TGLinkPreviewFileIdOfPhoto(videoType.cover);
			if (cover)
				return cover;
			return TGLinkPreviewFileIdOfThumbnail(videoType.video.thumbnail);
		}
		case TDLinkPreviewTypeKindLinkPreviewTypeEmbeddedAnimationPlayer: {
			TDLinkPreviewTypeEmbeddedAnimationPlayer *player = (TDLinkPreviewTypeEmbeddedAnimationPlayer *)type;
			NSNumber *thumbnail = TGLinkPreviewFileIdOfPhoto(player.thumbnail);
			if (thumbnail)
				return thumbnail;
			return TGLinkPreviewFileIdOfThumbnail(player.animation.thumbnail);
		}
		case TDLinkPreviewTypeKindLinkPreviewTypeEmbeddedAudioPlayer:
			return TGLinkPreviewFileIdOfPhoto(((TDLinkPreviewTypeEmbeddedAudioPlayer *)type).thumbnail);
		case TDLinkPreviewTypeKindLinkPreviewTypeEmbeddedVideoPlayer: {
			TDLinkPreviewTypeEmbeddedVideoPlayer *player = (TDLinkPreviewTypeEmbeddedVideoPlayer *)type;
			NSNumber *thumbnail = TGLinkPreviewFileIdOfPhoto(player.thumbnail);
			if (thumbnail)
				return thumbnail;
			return TGLinkPreviewFileIdOfThumbnail(player.video.thumbnail);
		}
		case TDLinkPreviewTypeKindLinkPreviewTypeAlbum:
		case TDLinkPreviewTypeKindLinkPreviewTypeAudio:
		case TDLinkPreviewTypeKindLinkPreviewTypeBackground:
		case TDLinkPreviewTypeKindLinkPreviewTypeChannelBoost:
		case TDLinkPreviewTypeKindLinkPreviewTypeChat:
		case TDLinkPreviewTypeKindLinkPreviewTypeDirectMessagesChat:
		case TDLinkPreviewTypeKindLinkPreviewTypeDocument:
		case TDLinkPreviewTypeKindLinkPreviewTypeExternalAudio:
		case TDLinkPreviewTypeKindLinkPreviewTypeExternalVideo:
		case TDLinkPreviewTypeKindLinkPreviewTypeGiftAuction:
		case TDLinkPreviewTypeKindLinkPreviewTypeGiftCollection:
		case TDLinkPreviewTypeKindLinkPreviewTypeGroupCall:
		case TDLinkPreviewTypeKindLinkPreviewTypeInvoice:
		case TDLinkPreviewTypeKindLinkPreviewTypeLiveStory:
		case TDLinkPreviewTypeKindLinkPreviewTypeMessage:
		case TDLinkPreviewTypeKindLinkPreviewTypePremiumGiftCode:
		case TDLinkPreviewTypeKindLinkPreviewTypeRequestManagedBot:
		case TDLinkPreviewTypeKindLinkPreviewTypeShareableChatFolder:
		case TDLinkPreviewTypeKindLinkPreviewTypeSticker:
		case TDLinkPreviewTypeKindLinkPreviewTypeStickerSet:
		case TDLinkPreviewTypeKindLinkPreviewTypeStory:
		case TDLinkPreviewTypeKindLinkPreviewTypeStoryAlbum:
		case TDLinkPreviewTypeKindLinkPreviewTypeSupergroupBoost:
		case TDLinkPreviewTypeKindLinkPreviewTypeTextCompositionStyle:
		case TDLinkPreviewTypeKindLinkPreviewTypeTheme:
		case TDLinkPreviewTypeKindLinkPreviewTypeUnsupported:
		case TDLinkPreviewTypeKindLinkPreviewTypeUpgradedGift:
		case TDLinkPreviewTypeKindLinkPreviewTypeUser:
		case TDLinkPreviewTypeKindLinkPreviewTypeVideoChat:
		case TDLinkPreviewTypeKindLinkPreviewTypeBotInvite:
		case TDLinkPreviewTypeKindLinkPreviewTypeVideoNote:
		case TDLinkPreviewTypeKindLinkPreviewTypeVoiceNote:
		case TDLinkPreviewTypeKindUnknown:
			return nil;
	}
}

@implementation TGLinkPreviewPresentation

- (instancetype)initWithURL:(NSString *)url
				 displayUrl:(NSString *)displayUrl
				   siteName:(NSString *)siteName
					  title:(NSString *)title
				   bodyText:(NSString *)bodyText
				photoFileId:(NSNumber *)photoFileId
			 hasInstantView:(BOOL)hasInstantView
			  hasLargeMedia:(BOOL)hasLargeMedia
			 showLargeMedia:(BOOL)showLargeMedia
  showMediaAboveDescription:(BOOL)showMediaAboveDescription
			 showAboveText:(BOOL)showAboveText {
	self = [super init];
	if (!self)
		return nil;
	_url = [url copy];
	_displayUrl = [displayUrl copy];
	_siteName = [siteName copy];
	_title = [title copy];
	_bodyText = [bodyText copy];
	_photoFileId = photoFileId;
	_hasInstantView = hasInstantView;
	_hasLargeMedia = hasLargeMedia;
	_showLargeMedia = showLargeMedia;
	_showMediaAboveDescription = showMediaAboveDescription;
	_showAboveText = showAboveText;
	return self;
}

+ (nullable instancetype)presentationWithLinkPreview:(TDLinkPreview *)preview {
	if (!preview)
		return nil;
	return [[self alloc] initWithURL:preview.url
						  displayUrl:preview.displayUrl
						    siteName:preview.siteName
							   title:preview.title
							bodyText:preview.descriptionValue.text
						 photoFileId:TGLinkPreviewPhotoFileIdOfType(preview.type)
					  hasInstantView:preview.instantViewVersion > 0
					   hasLargeMedia:preview.hasLargeMedia
					  showLargeMedia:preview.showLargeMedia
		   showMediaAboveDescription:preview.showMediaAboveDescription
					   showAboveText:preview.showAboveText];
}

@end
