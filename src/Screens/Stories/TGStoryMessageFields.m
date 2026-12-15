#import "TGStoryMessageFields.h"
#import "TGMessagePresentation.h"
#import "TGMessagePreview.h"
#import "TGDateUtils.h"
#import "TGStrings.h"
#import "TGLocalization.h"

NSString *TGStoryMessagePreview(TGMessagePresentation *m) {
	NSString *text = m.text;
	if (text.length)
		return text;
	NSString *caption = m.captionText;
	if (caption.length)
		return caption;

	TDMessageContentKind kind = m.kind;
	if (kind == TDMessageContentKindMessagePhoto)
		return TGStr_Message_Photo();
	if (kind == TDMessageContentKindMessageVideo)
		return TGStr_Message_Video();
	if (kind == TDMessageContentKindMessageAnimation)
		return TGStr_Message_Animation();
	if (kind == TDMessageContentKindMessageVideoNote)
		return TGStr_Message_VideoMessage();
	if (kind == TDMessageContentKindMessageVoiceNote)
		return TGStr_Message_Audio();
	if (kind == TDMessageContentKindMessageAudio)
		return TGStr_SharedMedia_CategoryOther();
	if (kind == TDMessageContentKindMessageDocument)
		return TGStr_Message_File();
	if (kind == TDMessageContentKindMessageLocation)
		return TGStr_Map_Location();
	if (kind == TDMessageContentKindMessageContact)
		return TGStr_Attachment_Contact();
	if (kind == TDMessageContentKindMessagePoll)
		return TGStr_AttachmentMenu_Poll();
	return TGMessageKindLabel(kind);
}

NSString *TGStoryMessageStamp(TGMessagePresentation *m) {
	double when = [m.date isKindOfClass:NSNumber.class] ? [m.date doubleValue] : 0;
	if (when <= 0)
		return @"";
	return [TGDateUtils stringForFullDateAndTime:(int)when];
}
