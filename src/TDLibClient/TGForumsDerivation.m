#import "TGForumsDerivation.h"
#import "TDLib.h"
#import "TGDisappearingMedia.h"
#import "TGFlattenMessage.h"
#import "TGLocalization.h"
#import "TGMessagesDerivation.h"
#import "TGStrings.h"

NSString *TGForumsMessagePreview(TDMessage *message) {
	TDMessageContent *content = message.content;
	if (!content)
		return @"";
	if (TGMessageDisappears(message.rawJSON)) {
		NSString *disappearing = TGDisappearingMediaLabel(content.typeName);
		if (disappearing)
			return disappearing;
	}
	NSString *text = TGMessageContentText(content).text;
	if (text.length)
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
		case TDMessageContentKindMessageAudio:
			return TGStr_SharedMedia_CategoryOther();
		case TDMessageContentKindMessageDocument:
			return TGStr_Message_File();
		case TDMessageContentKindMessageSticker:
			return TGStr_Message_Sticker();
		case TDMessageContentKindMessageAnimation:
			return TGStr_Message_Animation();
		case TDMessageContentKindMessageLocation:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageContact:
			return TGStr_Message_Contact();
		case TDMessageContentKindMessagePoll:
			return TGStr_Watch_Message_Poll();
		case TDMessageContentKindMessageForumTopicCreated:
			return TGStr_Notification_ForumTopicCreated();
		case TDMessageContentKindMessageForumTopicEdited: {
			TDMessageForumTopicEdited *edited = (TDMessageForumTopicEdited *)content;
			if (edited.name.length)
				return TGStr_Notification_ForumTopicRenamed(edited.name);
			if (edited.editIconCustomEmojiId)
				return TGStr_Notification_ForumTopicIconOnlyChanged();
			return @"";
		}
		default:
			break;
	}
	return TGMessageContentKindLabel(content.rawJSON) ?: @"";
}
