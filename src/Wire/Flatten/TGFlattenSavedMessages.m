#import "TGFlattenSavedMessages.h"
#import "TGFlattenMessage.h"
#import "TGDisappearingMedia.h"
#import "TGMediaPreviewName.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

static TDFormattedText *TGSavedPreviewCaption(TDMessageContent *content) {
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto:
			return ((TDMessagePhoto *)content).caption;
		case TDMessageContentKindMessageVideo:
			return ((TDMessageVideo *)content).caption;
		case TDMessageContentKindMessageAnimation:
			return ((TDMessageAnimation *)content).caption;
		case TDMessageContentKindMessageAudio:
			return ((TDMessageAudio *)content).caption;
		case TDMessageContentKindMessageDocument:
			return ((TDMessageDocument *)content).caption;
		case TDMessageContentKindMessageVoiceNote:
			return ((TDMessageVoiceNote *)content).caption;
		default:
			return nil;
	}
}

NSString *TGSavedPreview(TDMessage *message) {
	TDMessageContent *content = message.content;
	if (!content)
		return @"";
	if (message.selfDestructType || TGMediaContentDisappears(content)) {
		NSString *disappearing = TGDisappearingMediaLabel(content);
		if (disappearing)
			return disappearing;
	}
	if ([content isKindOfClass:TDMessageText.class]) {
		NSString *body = ((TDMessageText *)content).text.text;
		if (body.length)
			return body;
	}
	NSString *caption = TGSavedPreviewCaption(content).text;
	if (caption.length)
		return caption;
	if (!content.typeName.length)
		return @"";
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto:
			return TGStr_Message_Photo();
		case TDMessageContentKindMessageVideo:
			return TGStr_Message_Video();
		case TDMessageContentKindMessageVideoNote:
			return TGStr_Message_VideoMessage();
		case TDMessageContentKindMessageVoiceNote:
			return TGStr_Message_Audio();
		case TDMessageContentKindMessageAudio:
			return TGMediaPreviewName(content) ?: TGStr_SharedMedia_CategoryOther();
		case TDMessageContentKindMessageDocument:
			return TGMediaPreviewName(content) ?: TGStr_Message_File();
		case TDMessageContentKindMessageSticker:
			return TGStr_Message_Sticker();
		case TDMessageContentKindMessageAnimation:
			return TGStr_Message_Animation();
		case TDMessageContentKindMessageAnimatedEmoji:
			return ((TDMessageAnimatedEmoji *)content).emoji ?: TGStr_Message_Emoji();
		case TDMessageContentKindMessageLocation:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageLiveLocation:
			return TGStr_Message_LiveLocation();
		case TDMessageContentKindMessageVenue:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageContact:
			return TGStr_Message_Contact();
		case TDMessageContentKindMessagePoll:
			return TGStr_Watch_Message_Poll();
		case TDMessageContentKindMessageDice: {
			NSString *emoji = ((TDMessageDice *)content).emoji;
			return emoji.length ? emoji : TGStr_Message_Dice();
		}
		case TDMessageContentKindMessageGame: {
			NSString *gameTitle = ((TDMessageGame *)content).game.title;
			return gameTitle.length ? gameTitle : TGStr_Message_Game();
		}
		case TDMessageContentKindMessageInvoice: {
			NSString *productTitle = ((TDMessageInvoice *)content).productInfo.title;
			return productTitle.length ? productTitle : TGStr_Watch_Message_Invoice();
		}
		case TDMessageContentKindMessageStory:
			return TGStr_Message_Story();
		case TDMessageContentKindMessagePaidMedia:
			return TGStr_Message_PaidMedia();
		case TDMessageContentKindMessageChecklist: {
			NSString *checklistTitle = ((TDMessageChecklist *)content).list.title.text;
			return checklistTitle.length ? checklistTitle : TGStr_Attachment_Todo();
		}
		case TDMessageContentKindMessageRichMessage:
			return TGStr_Attachment_Article();
		default:
			break;
	}
	return TGMessageContentKindLabel(content) ?: @"";
}
