#import "TGDirectMessagesDerivation.h"
#import "TDLib.h"
#import "TGDisappearingMedia.h"
#import "TGFlattenMessage.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static NSString *TGDMNonEmpty(NSString *value) {
	return value.length ? value : nil;
}

static TDFormattedText *TGDMTextOf(TDMessageContent *content) {
	switch (content.kind) {
		case TDMessageContentKindMessageText:
			return ((TDMessageText *)content).text;
		case TDMessageContentKindMessagePollOptionAdded:
			return ((TDMessagePollOptionAdded *)content).text;
		case TDMessageContentKindMessagePollOptionDeleted:
			return ((TDMessagePollOptionDeleted *)content).text;
		case TDMessageContentKindMessageGiftedPremium:
			return ((TDMessageGiftedPremium *)content).text;
		case TDMessageContentKindMessagePremiumGiftCode:
			return ((TDMessagePremiumGiftCode *)content).text;
		case TDMessageContentKindMessageGift:
			return ((TDMessageGift *)content).text;
		case TDMessageContentKindMessageUpgradedGift:
			return ((TDMessageUpgradedGift *)content).text;
		default:
			return nil;
	}
}

static TDFormattedText *TGDMCaptionOf(TDMessageContent *content) {
	switch (content.kind) {
		case TDMessageContentKindMessageAnimation:
			return ((TDMessageAnimation *)content).caption;
		case TDMessageContentKindMessageAudio:
			return ((TDMessageAudio *)content).caption;
		case TDMessageContentKindMessageDocument:
			return ((TDMessageDocument *)content).caption;
		case TDMessageContentKindMessagePaidMedia:
			return ((TDMessagePaidMedia *)content).caption;
		case TDMessageContentKindMessagePhoto:
			return ((TDMessagePhoto *)content).caption;
		case TDMessageContentKindMessageVideo:
			return ((TDMessageVideo *)content).caption;
		case TDMessageContentKindMessageVoiceNote:
			return ((TDMessageVoiceNote *)content).caption;
		default:
			return nil;
	}
}

static NSString *TGDMMediaName(TDMessageContent *content) {
	if (content.kind == TDMessageContentKindMessageDocument)
		return TGDMNonEmpty(((TDMessageDocument *)content).document.fileName);
	if (content.kind == TDMessageContentKindMessageAudio) {
		TDAudio *audio = ((TDMessageAudio *)content).audio;
		NSString *title = TGDMNonEmpty(audio.title);
		NSString *performer = TGDMNonEmpty(audio.performer);
		if (title && performer)
			return [NSString stringWithFormat:@"%@ — %@", title, performer];
		if (title)
			return title;
		if (performer)
			return performer;
		return TGDMNonEmpty(audio.fileName);
	}
	return nil;
}

NSString *TGDirectMessagesPreviewText(TDMessage *message) {
	TDMessageContent *content = message.content;
	if (!content)
		return @"";
	if (TGMessageDisappears(message.rawJSON)) {
		NSString *disappearing = TGDisappearingMediaLabel(content.typeName);
		if (disappearing)
			return disappearing;
	}
	NSString *text = TGDMTextOf(content).text;
	if (text.length)
		return text;
	NSString *caption = TGDMCaptionOf(content).text;
	if (caption.length)
		return caption;
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto:
			return TGStr_Message_Photo();
		case TDMessageContentKindMessageVideo:
			return TGStr_Message_Video();
		case TDMessageContentKindMessageVideoNote:
			return TGStr_Message_VideoMessage();
		case TDMessageContentKindMessageVoiceNote:
			return TGStr_Message_Audio();
		case TDMessageContentKindMessageSticker:
			return TGStr_Message_Sticker();
		case TDMessageContentKindMessageDocument:
			return TGDMMediaName(content) ?: TGStr_Message_File();
		case TDMessageContentKindMessageAudio:
			return TGDMMediaName(content) ?: TGStr_SharedMedia_CategoryOther();
		case TDMessageContentKindMessageAnimation:
			return TGStr_Message_Animation();
		case TDMessageContentKindMessageLocation:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageContact:
			return TGStr_Message_Contact();
		case TDMessageContentKindMessagePoll:
			return TGStr_Watch_Message_Poll();
		default:
			break;
	}
	return TGMessageContentKindLabel(content.rawJSON) ?: @"";
}
