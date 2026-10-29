#import "TGFlattenSavedMessages.h"
#import "TGFlattenMessage.h"
#import "TGDisappearingMedia.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"
#import "TGMediaPreviewName.h"
#import "TGFlattenValues.h"

NSString *TGSavedPreview(NSDictionary *message) {
	if (![message isKindOfClass:NSDictionary.class])
		return @"";
	NSDictionary *content = TGFlattenDictOf(message)[@"content"];
	if (![content isKindOfClass:NSDictionary.class])
		return @"";
	NSString *type = [TGFlattenDictOf(content)[@"@type"] isKindOfClass:NSString.class] ? TGFlattenDictOf(content)[@"@type"] : @"";
	NSString *disappearing = TGMessageDisappears(message) ? TGDisappearingMediaLabel([TDMessageContent objectWithJSON:content]) : nil;
	if (disappearing)
		return disappearing;
	NSDictionary *text = TGFlattenDictOf(content)[@"text"];
	if ([text isKindOfClass:NSDictionary.class]) {
		NSString *body = TGFlattenDictOf(text)[@"text"];
		if ([body isKindOfClass:NSString.class] && TGFlattenLength(body))
			return body;
	}
	NSDictionary *caption = TGFlattenDictOf(content)[@"caption"];
	if ([caption isKindOfClass:NSDictionary.class]) {
		NSString *body = TGFlattenDictOf(caption)[@"text"];
		if ([body isKindOfClass:NSString.class] && TGFlattenLength(body))
			return body;
	}
	if (!TGFlattenLength(type))
		return @"";
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(type);
	switch (contentKind) {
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
			return TGFlattenDictOf(content)[@"emoji"] ?: TGStr_Message_Emoji();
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
			NSString *emoji = TGFlattenDictOf(content)[@"emoji"];
			return [emoji isKindOfClass:NSString.class] && TGFlattenLength(emoji)
				? emoji
				: TGStr_Message_Dice();
		}
		case TDMessageContentKindMessageGame: {
			NSString *gameTitle = TGFlattenDictOf(TGFlattenDictOf(content)[@"game"])[@"title"];
			return [gameTitle isKindOfClass:NSString.class] && TGFlattenLength(gameTitle)
				? gameTitle
				: TGStr_Message_Game();
		}
		case TDMessageContentKindMessageInvoice: {
			id productTitle = TGFlattenDictOf(TGFlattenDictOf(content)[@"product_info"])[@"title"] ?: TGFlattenDictOf(content)[@"title"];
			return [productTitle isKindOfClass:NSString.class] && [productTitle length]
				? productTitle
				: TGStr_Watch_Message_Invoice();
		}
		case TDMessageContentKindMessageStory:
			return TGStr_Message_Story();
		case TDMessageContentKindMessagePaidMedia:
			return TGStr_Message_PaidMedia();
		case TDMessageContentKindMessageChecklist: {
			NSString *checklistTitle = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"list"])[@"title"])[@"text"];
			return [checklistTitle isKindOfClass:NSString.class] && TGFlattenLength(checklistTitle)
				? checklistTitle
				: TGStr_Attachment_Todo();
		}
		case TDMessageContentKindMessageRichMessage:
			return TGStr_Attachment_Article();
		default:
			break;
	}
	return TGMessageContentKindLabel([TDMessageContent objectWithJSON:content]) ?: @"";
}