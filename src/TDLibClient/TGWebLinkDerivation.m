#import "TGWebLinkDerivation.h"
#import "TGWebPageDerivation.h"
#import "TDAnimation.h"
#import "TDAudio.h"
#import "TDChatInviteLinkInfo.h"
#import "TDChatPhotoInfo.h"
#import "TDDeepLinkInfo.h"
#import "TDDocument.h"
#import "TDFile.h"
#import "TDFormattedText.h"
#import "TDInternalLinkType.h"
#import "TDInternalLinkTypeAttachmentMenuBot.h"
#import "TDInternalLinkTypeAuthenticationCode.h"
#import "TDInternalLinkTypeBackground.h"
#import "TDInternalLinkTypeBotAddToChannel.h"
#import "TDInternalLinkTypeBotStart.h"
#import "TDInternalLinkTypeBotStartInGroup.h"
#import "TDInternalLinkTypeCallsPage.h"
#import "TDInternalLinkTypeChatBoost.h"
#import "TDInternalLinkTypeChatFolderInvite.h"
#import "TDInternalLinkTypeChatInvite.h"
#import "TDInternalLinkTypeContactsPage.h"
#import "TDInternalLinkTypeDirectMessagesChat.h"
#import "TDInternalLinkTypeGame.h"
#import "TDInternalLinkTypeGroupCall.h"
#import "TDInternalLinkTypeInstantView.h"
#import "TDInternalLinkTypeInvoice.h"
#import "TDInternalLinkTypeLanguagePack.h"
#import "TDInternalLinkTypeLiveStory.h"
#import "TDInternalLinkTypeMainWebApp.h"
#import "TDInternalLinkTypeMessage.h"
#import "TDInternalLinkTypeMessageDraft.h"
#import "TDInternalLinkTypeMyProfilePage.h"
#import "TDInternalLinkTypeOauth.h"
#import "TDInternalLinkTypePassportDataRequest.h"
#import "TDInternalLinkTypePremiumFeaturesPage.h"
#import "TDInternalLinkTypePremiumGiftCode.h"
#import "TDInternalLinkTypePremiumGiftPurchase.h"
#import "TDInternalLinkTypePublicChat.h"
#import "TDInternalLinkTypeSettings.h"
#import "TDInternalLinkTypeStickerSet.h"
#import "TDInternalLinkTypeStory.h"
#import "TDInternalLinkTypeTheme.h"
#import "TDInternalLinkTypeUnknownDeepLink.h"
#import "TDInternalLinkTypeUpgradedGift.h"
#import "TDInternalLinkTypeUserPhoneNumber.h"
#import "TDInternalLinkTypeUserToken.h"
#import "TDInternalLinkTypeVideoChat.h"
#import "TDInternalLinkTypeWebApp.h"
#import "TDLinkPreview.h"
#import "TDLinkPreviewType.h"
#import "TDLinkPreviewTypeArticle.h"
#import "TDLinkPreviewTypeApp.h"
#import "TDLinkPreviewTypeAnimation.h"
#import "TDLinkPreviewTypeAudio.h"
#import "TDLinkPreviewTypeDocument.h"
#import "TDLinkPreviewTypeEmbeddedAnimationPlayer.h"
#import "TDLinkPreviewTypeEmbeddedAudioPlayer.h"
#import "TDLinkPreviewTypeEmbeddedVideoPlayer.h"
#import "TDLinkPreviewTypeExternalAudio.h"
#import "TDLinkPreviewTypeExternalVideo.h"
#import "TDLinkPreviewTypePhoto.h"
#import "TDLinkPreviewTypeSticker.h"
#import "TDLinkPreviewTypeVideo.h"
#import "TDLinkPreviewTypeVoiceNote.h"
#import "TDLinkPreviewTypeWebApp.h"
#import "TDLinkPreviewTypeChat.h"
#import "TDLinkPreviewTypeUser.h"
#import "TDLoginUrlInfo.h"
#import "TDLoginUrlInfoOpen.h"
#import "TDLoginUrlInfoRequestConfirmation.h"
#import "TDOauthLinkInfo.h"
#import "TDPhoto.h"
#import "TDSettingsSection.h"
#import "TDSticker.h"
#import "TDThumbnail.h"
#import "TDTMeUrl.h"
#import "TDTMeUrlType.h"
#import "TDTMeUrlTypeChatInvite.h"
#import "TDTMeUrlTypeStickerSet.h"
#import "TDTMeUrlTypeSupergroup.h"
#import "TDTMeUrlTypeUser.h"
#import "TDVideo.h"
#import "TDVoiceNote.h"

static BOOL TGWebLinkKindSupported(NSString *kind) {
	static NSSet *unsupported = nil;
	if (!unsupported) {
		unsupported = [[NSSet alloc] initWithObjects:
				@"webApp", @"mainWebApp", @"attachmentMenuBot", @"passportDataRequest",
			@"premiumFeaturesPage",
			@"premiumGiftPurchase", @"starPurchase", @"restorePurchases",
			@"giftAuction", @"giftCollection",
			@"chatFolderInvite",
			@"requestManagedBot", @"textCompositionStyle", @"newStory",
			@"storyAlbum", @"liveStory", @"business", @"businessChat",
			@"chatSelection", nil];
	}
	return ![unsupported containsObject:kind];
}

static void TGWebLinkInternalFields(NSMutableDictionary *out, TDInternalLinkType *type) {
	switch (type.kind) {
		case TDInternalLinkTypeKindInternalLinkTypeAttachmentMenuBot:
			TGWebPageSetString(out, @"botUsername", ((TDInternalLinkTypeAttachmentMenuBot *)type).botUsername);
			TGWebPageSetString(out, @"url", ((TDInternalLinkTypeAttachmentMenuBot *)type).url);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeAuthenticationCode:
			TGWebPageSetString(out, @"code", ((TDInternalLinkTypeAuthenticationCode *)type).code);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeBackground:
			TGWebPageSetString(out, @"backgroundName", ((TDInternalLinkTypeBackground *)type).backgroundName);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeBotAddToChannel:
			TGWebPageSetString(out, @"botUsername", ((TDInternalLinkTypeBotAddToChannel *)type).botUsername);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeBotStart:
			TGWebPageSetString(out, @"botUsername", ((TDInternalLinkTypeBotStart *)type).botUsername);
			TGWebPageSetString(out, @"startParameter", ((TDInternalLinkTypeBotStart *)type).startParameter);
			out[@"autostart"] = @(((TDInternalLinkTypeBotStart *)type).autostart);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeBotStartInGroup:
			TGWebPageSetString(out, @"botUsername", ((TDInternalLinkTypeBotStartInGroup *)type).botUsername);
			TGWebPageSetString(out, @"startParameter", ((TDInternalLinkTypeBotStartInGroup *)type).startParameter);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeCallsPage:
			TGWebPageSetString(out, @"section", ((TDInternalLinkTypeCallsPage *)type).section);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeContactsPage:
			TGWebPageSetString(out, @"section", ((TDInternalLinkTypeContactsPage *)type).section);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeChatBoost:
			TGWebPageSetString(out, @"url", ((TDInternalLinkTypeChatBoost *)type).url);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeChatFolderInvite:
			TGWebPageSetString(out, @"inviteLink", ((TDInternalLinkTypeChatFolderInvite *)type).inviteLink);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeChatInvite:
			TGWebPageSetString(out, @"inviteLink", ((TDInternalLinkTypeChatInvite *)type).inviteLink);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeDirectMessagesChat:
			TGWebPageSetString(out, @"username", ((TDInternalLinkTypeDirectMessagesChat *)type).channelUsername);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeGame:
			TGWebPageSetString(out, @"botUsername", ((TDInternalLinkTypeGame *)type).botUsername);
			TGWebPageSetString(out, @"gameShortName", ((TDInternalLinkTypeGame *)type).gameShortName);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeGroupCall:
			TGWebPageSetString(out, @"inviteLink", ((TDInternalLinkTypeGroupCall *)type).inviteLink);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeInstantView:
			TGWebPageSetString(out, @"url", ((TDInternalLinkTypeInstantView *)type).url);
			TGWebPageSetString(out, @"fallbackUrl", ((TDInternalLinkTypeInstantView *)type).fallbackUrl);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeInvoice:
			TGWebPageSetString(out, @"invoiceName", ((TDInternalLinkTypeInvoice *)type).invoiceName);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeLanguagePack:
			TGWebPageSetString(out, @"languagePackId", ((TDInternalLinkTypeLanguagePack *)type).languagePackId);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeLiveStory:
			TGWebPageSetString(out, @"username", ((TDInternalLinkTypeLiveStory *)type).storyPosterUsername);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeMainWebApp:
			TGWebPageSetString(out, @"botUsername", ((TDInternalLinkTypeMainWebApp *)type).botUsername);
			TGWebPageSetString(out, @"startParameter", ((TDInternalLinkTypeMainWebApp *)type).startParameter);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeMessage:
			TGWebPageSetString(out, @"url", ((TDInternalLinkTypeMessage *)type).url);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeMessageDraft: {
			TDFormattedText *draft = ((TDInternalLinkTypeMessageDraft *)type).text;
			TGWebPageSetString(out, @"draftText", draft.text);
			return;
		}
		case TDInternalLinkTypeKindInternalLinkTypeMyProfilePage:
			TGWebPageSetString(out, @"section", ((TDInternalLinkTypeMyProfilePage *)type).section);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeOauth:
			TGWebPageSetString(out, @"url", ((TDInternalLinkTypeOauth *)type).url);
			return;
		case TDInternalLinkTypeKindInternalLinkTypePassportDataRequest:
			out[@"botUserId"] = @(((TDInternalLinkTypePassportDataRequest *)type).botUserId);
			return;
		case TDInternalLinkTypeKindInternalLinkTypePremiumFeaturesPage:
			TGWebPageSetString(out, @"referrer", ((TDInternalLinkTypePremiumFeaturesPage *)type).referrer);
			return;
		case TDInternalLinkTypeKindInternalLinkTypePremiumGiftCode:
			TGWebPageSetString(out, @"code", ((TDInternalLinkTypePremiumGiftCode *)type).code);
			return;
		case TDInternalLinkTypeKindInternalLinkTypePremiumGiftPurchase:
			TGWebPageSetString(out, @"referrer", ((TDInternalLinkTypePremiumGiftPurchase *)type).referrer);
			return;
		case TDInternalLinkTypeKindInternalLinkTypePublicChat:
			TGWebPageSetString(out, @"username", ((TDInternalLinkTypePublicChat *)type).chatUsername);
			TGWebPageSetString(out, @"draftText", ((TDInternalLinkTypePublicChat *)type).draftText);
			out[@"openProfile"] = @(((TDInternalLinkTypePublicChat *)type).openProfile);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeSettings: {
			TDSettingsSection *section = ((TDInternalLinkTypeSettings *)type).section;
			TGWebPageSetString(out, @"section", TGWebPageKindName(section.typeName, @"settingsSection"));
			return;
		}
		case TDInternalLinkTypeKindInternalLinkTypeStickerSet:
			TGWebPageSetString(out, @"stickerSetName", ((TDInternalLinkTypeStickerSet *)type).stickerSetName);
			out[@"expectCustomEmoji"] = @(((TDInternalLinkTypeStickerSet *)type).expectCustomEmoji);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeStory:
			TGWebPageSetString(out, @"username", ((TDInternalLinkTypeStory *)type).storyPosterUsername);
			out[@"storyId"] = @(((TDInternalLinkTypeStory *)type).storyId);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeTheme:
			TGWebPageSetString(out, @"themeName", ((TDInternalLinkTypeTheme *)type).themeName);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeUnknownDeepLink:
			TGWebPageSetString(out, @"deepLink", ((TDInternalLinkTypeUnknownDeepLink *)type).link);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeUpgradedGift:
			TGWebPageSetString(out, @"upgradedGiftName", ((TDInternalLinkTypeUpgradedGift *)type).name);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeUserPhoneNumber:
			TGWebPageSetString(out, @"phoneNumber", ((TDInternalLinkTypeUserPhoneNumber *)type).phoneNumber);
			TGWebPageSetString(out, @"draftText", ((TDInternalLinkTypeUserPhoneNumber *)type).draftText);
			out[@"openProfile"] = @(((TDInternalLinkTypeUserPhoneNumber *)type).openProfile);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeUserToken:
			TGWebPageSetString(out, @"token", ((TDInternalLinkTypeUserToken *)type).token);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeVideoChat:
			TGWebPageSetString(out, @"username", ((TDInternalLinkTypeVideoChat *)type).chatUsername);
			TGWebPageSetString(out, @"inviteHash", ((TDInternalLinkTypeVideoChat *)type).inviteHash);
			out[@"isLiveStream"] = @(((TDInternalLinkTypeVideoChat *)type).isLiveStream);
			return;
		case TDInternalLinkTypeKindInternalLinkTypeWebApp:
			TGWebPageSetString(out, @"botUsername", ((TDInternalLinkTypeWebApp *)type).botUsername);
			TGWebPageSetString(out, @"webAppShortName", ((TDInternalLinkTypeWebApp *)type).webAppShortName);
			TGWebPageSetString(out, @"startParameter", ((TDInternalLinkTypeWebApp *)type).startParameter);
			return;
		default:
			return;
	}
}

NSDictionary *TGWebLinkInternalInfo(TDInternalLinkType *type, NSString *original) {
	if (!type)
		return nil;
	NSString *kind = TGWebPageKindName(type.typeName, @"internalLinkType");
	if (!kind)
		return nil;
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	out[@"kind"] = kind;
	out[@"supported"] = @(TGWebLinkKindSupported(kind));
	TGWebPageSetString(out, @"link", original);
	TGWebLinkInternalFields(out, type);
	return out;
}

NSDictionary *TGWebLinkLoginUrlInfo(TDLoginUrlInfo *info) {
	if (!info)
		return nil;
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	switch (info.kind) {
		case TDLoginUrlInfoKindLoginUrlInfoOpen: {
			TDLoginUrlInfoOpen *open = (TDLoginUrlInfoOpen *)info;
			TGWebPageSetString(out, @"url", open.url);
			out[@"needsConfirmation"] = @(!open.skipConfirmation);
			return out;
		}
		case TDLoginUrlInfoKindLoginUrlInfoRequestConfirmation: {
			TDLoginUrlInfoRequestConfirmation *confirmation = (TDLoginUrlInfoRequestConfirmation *)info;
			TGWebPageSetString(out, @"url", confirmation.url);
			out[@"needsConfirmation"] = @YES;
			TGWebPageSetString(out, @"domain", confirmation.domain);
			out[@"botUserId"] = @(confirmation.botUserId);
			out[@"requestWriteAccess"] = @(confirmation.requestWriteAccess);
			return out;
		}
		default:
			return nil;
	}
}

NSDictionary *TGWebLinkOauthInfo(TDOauthLinkInfo *info) {
	if (!info)
		return nil;
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	out[@"userId"] = @(info.userId);
	TGWebPageSetString(out, @"url", info.url);
	TGWebPageSetString(out, @"domain", info.domain);
	out[@"fromApp"] = @(info.fromApp);
	TGWebPageSetString(out, @"verifiedAppName", info.verifiedAppName);
	out[@"botUserId"] = @(info.botUserId);
	out[@"requestWriteAccess"] = @(info.requestWriteAccess);
	out[@"requestPhoneNumberAccess"] = @(info.requestPhoneNumberAccess);
	TGWebPageSetString(out, @"browser", info.browser);
	TGWebPageSetString(out, @"platform", info.platform);
	TGWebPageSetString(out, @"location", info.location);
	out[@"matchCodeFirst"] = @(info.matchCodeFirst);
	NSMutableArray *codes = [NSMutableArray array];
	for (NSString *code in info.matchCodes) {
		if (code.length)
			[codes addObject:code];
	}
	out[@"matchCodes"] = codes;
	return out;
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

static NSDictionary *TGWebLinkChatInviteFields(TDTMeUrlTypeChatInvite *type) {
	TDChatInviteLinkInfo *info = type.info;
	if (!info)
		return @{};
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	TGWebPageSetString(out, @"title", info.title);
	out[@"memberCount"] = @(info.memberCount);
	if (info.chatId)
		out[@"chatId"] = @(info.chatId);
	NSNumber *photoId = TGWebPageFileId(info.photo.small);
	if (photoId)
		out[@"photoFileId"] = photoId;
	return out;
}

NSArray *TGWebLinkTMeUrls(NSArray<TDTMeUrl *> *urls) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDTMeUrl *entry in urls) {
		TDTMeUrlType *type = entry.type;
		NSString *kind = TGWebPageKindName(type.typeName, @"tMeUrlType");
		if (!kind)
			continue;
		NSMutableDictionary *flat = [NSMutableDictionary dictionary];
		TGWebPageSetString(flat, @"url", entry.url);
		flat[@"kind"] = kind;
		switch (type.kind) {
			case TDTMeUrlTypeKindTMeUrlTypeUser:
				flat[@"userId"] = @(((TDTMeUrlTypeUser *)type).userId);
				break;
			case TDTMeUrlTypeKindTMeUrlTypeSupergroup:
				flat[@"supergroupId"] = @(((TDTMeUrlTypeSupergroup *)type).supergroupId);
				break;
			case TDTMeUrlTypeKindTMeUrlTypeStickerSet:
				flat[@"stickerSetId"] = @(((TDTMeUrlTypeStickerSet *)type).stickerSetId);
				break;
			case TDTMeUrlTypeKindTMeUrlTypeChatInvite:
				[flat addEntriesFromDictionary:TGWebLinkChatInviteFields((TDTMeUrlTypeChatInvite *)type)];
				break;
			default:
				break;
		}
		[out addObject:flat];
	}
	return out;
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
