#import "TGSearchDerivation.h"
#import "TDLib.h"
#import "TGDisappearingMedia.h"
#import "TGFlattenMessage.h"
#import "TGLocalization.h"
#import "TGMessagesDerivation.h"
#import "TGStrings.h"

NSString *TGSearchTextForContent(TDMessageContent *content) {
	if (!content)
		return @"";
	if (TGMediaContentDisappears(content.rawJSON)) {
		NSString *disappearing = TGDisappearingMediaLabel(content.typeName);
		if (disappearing)
			return disappearing;
	}
	NSString *text = TGMessageContentText(content).text;
	if (text)
		return text;
	NSString *caption = TGMessageContentCaption(content).text;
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
		case TDMessageContentKindMessageAnimation:
			return TGStr_Message_Animation();
		case TDMessageContentKindMessageSticker:
			return TGStr_Message_Sticker();
		case TDMessageContentKindMessageLocation:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageLiveLocation:
			return TGStr_Message_LiveLocation();
		case TDMessageContentKindMessageContact:
			return TGStr_Message_Contact();
		case TDMessageContentKindMessagePoll:
			return TGStr_Watch_Message_Poll();
		case TDMessageContentKindMessageCall:
			return TGStr_Conversation_Call();
		case TDMessageContentKindMessageDocument: {
			NSString *name = ((TDMessageDocument *)content).document.fileName;
			return name.length ? name : TGStr_Message_File();
		}
		case TDMessageContentKindMessageAudio: {
			NSString *title = ((TDMessageAudio *)content).audio.title;
			return title.length ? title : TGStr_SharedMedia_CategoryOther();
		}
		default:
			break;
	}
	return TGMessageContentKindLabel(content.rawJSON) ?: @"";
}

NSNumber *TGSearchPhotoIdForContent(TDMessageContent *content) {
	if (!content)
		return nil;
	TDThumbnail *thumbnail = nil;
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto: {
			TDPhotoSize *largest = ((TDMessagePhoto *)content).photo.sizes.lastObject;
			return largest.photo ? @(largest.photo.identifier) : nil;
		}
		case TDMessageContentKindMessageVideo:
			thumbnail = ((TDMessageVideo *)content).video.thumbnail;
			break;
		case TDMessageContentKindMessageVideoNote:
			thumbnail = ((TDMessageVideoNote *)content).videoNote.thumbnail;
			break;
		case TDMessageContentKindMessageAnimation:
			thumbnail = ((TDMessageAnimation *)content).animation.thumbnail;
			break;
		case TDMessageContentKindMessageDocument:
			thumbnail = ((TDMessageDocument *)content).document.thumbnail;
			break;
		case TDMessageContentKindMessageSticker:
			thumbnail = ((TDMessageSticker *)content).sticker.thumbnail;
			break;
		default:
			break;
	}
	return thumbnail.file ? @(thumbnail.file.identifier) : nil;
}
