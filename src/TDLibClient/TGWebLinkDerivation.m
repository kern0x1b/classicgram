#import "TGWebLinkDerivation.h"
#import "TGWebPageDerivation.h"
#import "TDLib.h"

BOOL TGWebLinkTypeSupported(TDInternalLinkType *type) {
	switch (type.kind) {
		case TDInternalLinkTypeKindInternalLinkTypeWebApp:
		case TDInternalLinkTypeKindInternalLinkTypeMainWebApp:
		case TDInternalLinkTypeKindInternalLinkTypeAttachmentMenuBot:
		case TDInternalLinkTypeKindInternalLinkTypePassportDataRequest:
		case TDInternalLinkTypeKindInternalLinkTypePremiumFeaturesPage:
		case TDInternalLinkTypeKindInternalLinkTypePremiumGiftPurchase:
		case TDInternalLinkTypeKindInternalLinkTypeStarPurchase:
		case TDInternalLinkTypeKindInternalLinkTypeRestorePurchases:
		case TDInternalLinkTypeKindInternalLinkTypeGiftAuction:
		case TDInternalLinkTypeKindInternalLinkTypeGiftCollection:
		case TDInternalLinkTypeKindInternalLinkTypeChatFolderInvite:
		case TDInternalLinkTypeKindInternalLinkTypeRequestManagedBot:
		case TDInternalLinkTypeKindInternalLinkTypeTextCompositionStyle:
		case TDInternalLinkTypeKindInternalLinkTypeNewStory:
		case TDInternalLinkTypeKindInternalLinkTypeStoryAlbum:
		case TDInternalLinkTypeKindInternalLinkTypeLiveStory:
		case TDInternalLinkTypeKindInternalLinkTypeBusinessChat:
		case TDInternalLinkTypeKindInternalLinkTypeChatSelection:
			return NO;
		default:
			return YES;
	}
}

NSString *TGWebLinkDeepLinkText(TDDeepLinkInfo *info) {
	NSString *text = info.text.text;
	if (text.length)
		return text;
	return nil;
}

BOOL TGWebLinkDeepLinkNeedsUpdate(TDDeepLinkInfo *info) {
	return info.needUpdateApplication;
}

static BOOL TGWebLinkPreviewIsPhotoKind(TDLinkPreviewType *type) {
	switch (type.kind) {
		case TDLinkPreviewTypeKindLinkPreviewTypeArticle:
		case TDLinkPreviewTypeKindLinkPreviewTypeApp:
		case TDLinkPreviewTypeKindLinkPreviewTypePhoto:
		case TDLinkPreviewTypeKindLinkPreviewTypeWebApp:
		case TDLinkPreviewTypeKindLinkPreviewTypeUser:
		case TDLinkPreviewTypeKindLinkPreviewTypeChat:
			return YES;
		default:
			return NO;
	}
}

static void TGWebLinkPreviewPhotos(NSMutableDictionary *out, TDLinkPreviewType *type) {
	switch (type.kind) {
		case TDLinkPreviewTypeKindLinkPreviewTypeArticle:
			TGWebPageAddPhoto(out, ((TDLinkPreviewTypeArticle *)type).photo);
			return;
		case TDLinkPreviewTypeKindLinkPreviewTypeApp:
			TGWebPageAddPhoto(out, ((TDLinkPreviewTypeApp *)type).photo);
			return;
		case TDLinkPreviewTypeKindLinkPreviewTypePhoto:
			TGWebPageAddPhoto(out, ((TDLinkPreviewTypePhoto *)type).photo);
			return;
		case TDLinkPreviewTypeKindLinkPreviewTypeWebApp:
			TGWebPageAddPhoto(out, ((TDLinkPreviewTypeWebApp *)type).photo);
			return;
		case TDLinkPreviewTypeKindLinkPreviewTypeEmbeddedAnimationPlayer:
			if (!out[@"photoFileId"])
				TGWebPageAddPhoto(out, ((TDLinkPreviewTypeEmbeddedAnimationPlayer *)type).thumbnail);
			return;
		case TDLinkPreviewTypeKindLinkPreviewTypeEmbeddedAudioPlayer:
			if (!out[@"photoFileId"])
				TGWebPageAddPhoto(out, ((TDLinkPreviewTypeEmbeddedAudioPlayer *)type).thumbnail);
			return;
		case TDLinkPreviewTypeKindLinkPreviewTypeEmbeddedVideoPlayer:
			if (!out[@"photoFileId"])
				TGWebPageAddPhoto(out, ((TDLinkPreviewTypeEmbeddedVideoPlayer *)type).thumbnail);
			return;
		case TDLinkPreviewTypeKindLinkPreviewTypeVideo:
			if (!out[@"photoFileId"])
				TGWebPageAddPhoto(out, ((TDLinkPreviewTypeVideo *)type).cover);
			return;
		default:
			return;
	}
}

static void TGWebLinkPreviewVideo(NSMutableDictionary *out, TDVideo *video) {
	if (!video)
		return;
	NSNumber *fileId = TGWebPageFileId(video.video);
	if (fileId)
		out[@"mediaFileId"] = fileId;
	out[@"duration"] = @(video.duration);
	if (!out[@"photoFileId"])
		TGWebPageAddThumbnail(out, video.thumbnail);
}

static void TGWebLinkPreviewAnimation(NSMutableDictionary *out, TDAnimation *animation) {
	if (!animation)
		return;
	NSNumber *fileId = TGWebPageFileId(animation.animation);
	if (fileId)
		out[@"mediaFileId"] = fileId;
	out[@"duration"] = @(animation.duration);
	if (!out[@"photoFileId"])
		TGWebPageAddThumbnail(out, animation.thumbnail);
}

static void TGWebLinkPreviewAudio(NSMutableDictionary *out, TDAudio *audio) {
	if (!audio)
		return;
	NSNumber *fileId = TGWebPageFileId(audio.audio);
	if (fileId)
		out[@"mediaFileId"] = fileId;
	out[@"duration"] = @(audio.duration);
	TGWebPageSetString(out, @"fileName", audio.fileName);
}

static NSString *TGWebLinkPreviewMedia(NSMutableDictionary *out, TDLinkPreviewType *type) {
	switch (type.kind) {
		case TDLinkPreviewTypeKindLinkPreviewTypeVideo:
			TGWebLinkPreviewVideo(out, ((TDLinkPreviewTypeVideo *)type).video);
			return @"video";
		case TDLinkPreviewTypeKindLinkPreviewTypeEmbeddedVideoPlayer:
			TGWebLinkPreviewVideo(out, ((TDLinkPreviewTypeEmbeddedVideoPlayer *)type).video);
			return @"video";
		case TDLinkPreviewTypeKindLinkPreviewTypeAnimation:
			TGWebLinkPreviewAnimation(out, ((TDLinkPreviewTypeAnimation *)type).animation);
			return @"animation";
		case TDLinkPreviewTypeKindLinkPreviewTypeEmbeddedAnimationPlayer:
			TGWebLinkPreviewAnimation(out, ((TDLinkPreviewTypeEmbeddedAnimationPlayer *)type).animation);
			return @"animation";
		case TDLinkPreviewTypeKindLinkPreviewTypeVoiceNote: {
			TDVoiceNote *voice = ((TDLinkPreviewTypeVoiceNote *)type).voiceNote;
			NSNumber *fileId = TGWebPageFileId(voice.voice);
			if (fileId)
				out[@"mediaFileId"] = fileId;
			if (voice)
				out[@"duration"] = @(voice.duration);
			return @"voice";
		}
		case TDLinkPreviewTypeKindLinkPreviewTypeAudio:
			TGWebLinkPreviewAudio(out, ((TDLinkPreviewTypeAudio *)type).audio);
			return @"audio";
		case TDLinkPreviewTypeKindLinkPreviewTypeEmbeddedAudioPlayer:
			TGWebLinkPreviewAudio(out, ((TDLinkPreviewTypeEmbeddedAudioPlayer *)type).audio);
			return @"audio";
		case TDLinkPreviewTypeKindLinkPreviewTypeSticker: {
			TDSticker *sticker = ((TDLinkPreviewTypeSticker *)type).sticker;
			NSNumber *fileId = TGWebPageFileId(sticker.sticker);
			if (fileId)
				out[@"mediaFileId"] = fileId;
			if (sticker) {
				out[@"width"] = @(sticker.width);
				out[@"height"] = @(sticker.height);
			}
			return @"sticker";
		}
		case TDLinkPreviewTypeKindLinkPreviewTypeDocument: {
			TDDocument *document = ((TDLinkPreviewTypeDocument *)type).document;
			NSNumber *fileId = TGWebPageFileId(document.document);
			if (fileId)
				out[@"mediaFileId"] = fileId;
			if (document) {
				TGWebPageSetString(out, @"fileName", document.fileName);
				TGWebPageSetString(out, @"mimeType", document.mimeType);
			}
			return @"document";
		}
		default:
			return nil;
	}
}

static NSString *TGWebLinkPreviewExternal(NSMutableDictionary *out, TDLinkPreviewType *type) {
	switch (type.kind) {
		case TDLinkPreviewTypeKindLinkPreviewTypeExternalVideo: {
			TDLinkPreviewTypeExternalVideo *video = (TDLinkPreviewTypeExternalVideo *)type;
			TGWebPageSetString(out, @"externalUrl", video.url);
			TGWebPageSetString(out, @"mimeType", video.mimeType);
			out[@"duration"] = @(video.duration);
			out[@"width"] = @(video.width);
			out[@"height"] = @(video.height);
			return @"external";
		}
		case TDLinkPreviewTypeKindLinkPreviewTypeExternalAudio: {
			TDLinkPreviewTypeExternalAudio *audio = (TDLinkPreviewTypeExternalAudio *)type;
			TGWebPageSetString(out, @"externalUrl", audio.url);
			TGWebPageSetString(out, @"mimeType", audio.mimeType);
			out[@"duration"] = @(audio.duration);
			return @"external";
		}
		case TDLinkPreviewTypeKindLinkPreviewTypeEmbeddedAnimationPlayer:
			TGWebPageSetString(out, @"externalUrl", ((TDLinkPreviewTypeEmbeddedAnimationPlayer *)type).url);
			return nil;
		case TDLinkPreviewTypeKindLinkPreviewTypeEmbeddedAudioPlayer:
			TGWebPageSetString(out, @"externalUrl", ((TDLinkPreviewTypeEmbeddedAudioPlayer *)type).url);
			return nil;
		case TDLinkPreviewTypeKindLinkPreviewTypeEmbeddedVideoPlayer:
			TGWebPageSetString(out, @"externalUrl", ((TDLinkPreviewTypeEmbeddedVideoPlayer *)type).url);
			return nil;
		default:
			return nil;
	}
}

NSDictionary *TGWebLinkPreview(TDLinkPreview *preview) {
	if (!preview)
		return nil;
	TDLinkPreviewType *type = preview.type;
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	TGWebPageSetString(out, @"url", preview.url);
	TGWebPageSetString(out, @"displayUrl", preview.displayUrl);
	TGWebPageSetString(out, @"siteName", preview.siteName);
	TGWebPageSetString(out, @"title", preview.title);
	TGWebPageSetString(out, @"description", preview.descriptionValue.text);
	TGWebPageSetString(out, @"author", preview.author);
	TGWebPageSetString(out, @"kind", TGWebPageKindName(type.typeName, @"linkPreviewType"));
	out[@"hasLargeMedia"] = @(preview.hasLargeMedia);
	out[@"showLargeMedia"] = @(preview.showLargeMedia);
	out[@"showMediaAboveDescription"] = @(preview.showMediaAboveDescription);
	out[@"showAboveText"] = @(preview.showAboveText);
	out[@"skipConfirmation"] = @(preview.skipConfirmation);
	out[@"instantViewVersion"] = @(preview.instantViewVersion);
	out[@"hasInstantView"] = @(preview.instantViewVersion > 0);

	NSString *mediaKind = @"none";
	if (type) {
		TGWebLinkPreviewPhotos(out, type);
		if (TGWebLinkPreviewIsPhotoKind(type))
			mediaKind = out[@"photoFileId"] ? @"photo" : @"none";
		NSString *media = TGWebLinkPreviewMedia(out, type);
		if (media)
			mediaKind = media;
		NSString *external = TGWebLinkPreviewExternal(out, type);
		if (external)
			mediaKind = external;
	}
	out[@"mediaKind"] = mediaKind;
	return out;
}
