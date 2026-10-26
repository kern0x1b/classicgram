#import "TGFlattenSearch.h"
#import "TGDisappearingMedia.h"
#import "TGFlattenMessage.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDMessageContent.h"
#import "TGFlattenValues.h"

NSString *TGSearchTextForContent(NSDictionary *content) {
	if (![content isKindOfClass:NSDictionary.class])
		return @"";
	NSString *type = [TGFlattenDictOf(content)[@"@type"] isKindOfClass:NSString.class] ? TGFlattenDictOf(content)[@"@type"] : @"";
	if (TGMediaContentDisappears(content)) {
		NSString *disappearing = TGDisappearingMediaLabel(type);
		if (disappearing)
			return disappearing;
	}
	NSDictionary *text = TGFlattenDictOf(content)[@"text"];
	if ([text isKindOfClass:NSDictionary.class] && [TGFlattenDictOf(text)[@"text"] isKindOfClass:NSString.class])
		return TGFlattenDictOf(text)[@"text"];
	NSDictionary *caption = TGFlattenDictOf(content)[@"caption"];
	if ([caption isKindOfClass:NSDictionary.class] &&
		[TGFlattenDictOf(caption)[@"text"] isKindOfClass:NSString.class] &&
		[TGFlattenDictOf(caption)[@"text"] length])
		return TGFlattenDictOf(caption)[@"text"];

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
			NSDictionary *doc = TGFlattenDictOf(content)[@"document"];
			NSString *name = [doc isKindOfClass:NSDictionary.class] ? TGFlattenDictOf(doc)[@"file_name"] : nil;
			return [name isKindOfClass:NSString.class] && TGFlattenLength(name)
				? name
				: TGStr_Message_File();
		}
		case TDMessageContentKindMessageAudio: {
			NSDictionary *audio = TGFlattenDictOf(content)[@"audio"];
			NSString *title = [audio isKindOfClass:NSDictionary.class] ? TGFlattenDictOf(audio)[@"title"] : nil;
			return [title isKindOfClass:NSString.class] && TGFlattenLength(title)
				? title
				: TGStr_SharedMedia_CategoryOther();
		}
		default:
			break;
	}
	return TGMessageContentKindLabel(content) ?: @"";
}

NSNumber *TGSearchPhotoIdForContent(NSDictionary *content) {
	if (![content isKindOfClass:NSDictionary.class])
		return nil;
	NSString *type = [TGFlattenDictOf(content)[@"@type"] isKindOfClass:NSString.class] ? TGFlattenDictOf(content)[@"@type"] : @"";
	NSString *key = nil;
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(type);
	switch (contentKind) {
		case TDMessageContentKindMessagePhoto: {
			NSArray *sizes = TGFlattenDictOf(TGFlattenDictOf(content)[@"photo"])[@"sizes"];
			if ([sizes isKindOfClass:NSArray.class] && [TGFlattenCollectionOf(sizes) count]) {
				NSDictionary *largest = [sizes lastObject];
				if ([largest isKindOfClass:NSDictionary.class])
					return TGFlattenDictOf(TGFlattenDictOf(largest)[@"photo"])[@"id"];
			}
			return nil;
		}
		case TDMessageContentKindMessageVideo:
			key = @"video";
			break;
		case TDMessageContentKindMessageVideoNote:
			key = @"video_note";
			break;
		case TDMessageContentKindMessageAnimation:
			key = @"animation";
			break;
		case TDMessageContentKindMessageDocument:
			key = @"document";
			break;
		case TDMessageContentKindMessageSticker:
			key = @"sticker";
			break;
		default:
			break;
	}
	if (!key)
		return nil;
	NSDictionary *media = content[key];
	if (![media isKindOfClass:NSDictionary.class])
		return nil;
	NSDictionary *thumb = TGFlattenDictOf(media)[@"thumbnail"];
	if (![thumb isKindOfClass:NSDictionary.class])
		return nil;
	return TGFlattenDictOf(TGFlattenDictOf(thumb)[@"file"])[@"id"];
}
