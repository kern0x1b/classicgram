#import "TGInlineResultFields.h"
#import "TGInlineResultItem.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static NSString *TGInlineResultKindLabel(TDInlineQueryResultKind kind) {
	switch (kind) {
		case TDInlineQueryResultKindInlineQueryResultPhoto:
			return TGStr_Message_Photo();
		case TDInlineQueryResultKindInlineQueryResultVideo:
			return TGStr_Message_Video();
		case TDInlineQueryResultKindInlineQueryResultAnimation:
			return TGStr_Message_Animation();
		case TDInlineQueryResultKindInlineQueryResultSticker:
			return TGStr_Message_Sticker();
		case TDInlineQueryResultKindInlineQueryResultDocument:
			return TGStr_Message_File();
		case TDInlineQueryResultKindInlineQueryResultAudio:
			return TGStr_Attachment_Audio();
		case TDInlineQueryResultKindInlineQueryResultVoiceNote:
			return TGStr_Message_Audio();
		case TDInlineQueryResultKindInlineQueryResultLocation:
			return TGStr_Message_Location();
		case TDInlineQueryResultKindInlineQueryResultVenue:
			return TGStr_Story_Areas_Venue();
		case TDInlineQueryResultKindInlineQueryResultContact:
			return TGStr_Message_Contact();
		case TDInlineQueryResultKindInlineQueryResultGame:
			return TGStr_Message_Game();
		case TDInlineQueryResultKindInlineQueryResultArticle:
			return TGStr_Attachment_Article();
		case TDInlineQueryResultKindUnknown:
			return nil;
	}
}

NSString *TGInlineResultTitle(TGInlineResultItem *result) {
	return result.title.length ? result.title : TGInlineResultKindLabel(result.kind);
}

NSString *TGInlineResultSubtitle(TGInlineResultItem *result) {
	return result.detail ?: @"";
}

TGInlineResultItem *TGInlineResultObject(TGInlineResultItem *result) {
	return result;
}
