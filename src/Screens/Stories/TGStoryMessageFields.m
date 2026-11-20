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

	NSString *kind = [m.kind isKindOfClass:NSString.class] ? m.kind : nil;
	if ([kind isEqualToString:@"messagePhoto"])
		return TGStr_Message_Photo();
	if ([kind isEqualToString:@"messageVideo"])
		return TGStr_Message_Video();
	if ([kind isEqualToString:@"messageAnimation"])
		return TGStr_Message_Animation();
	if ([kind isEqualToString:@"messageVideoNote"])
		return TGStr_Message_VideoMessage();
	if ([kind isEqualToString:@"messageVoiceNote"])
		return TGStr_Message_Audio();
	if ([kind isEqualToString:@"messageAudio"])
		return TGStr_SharedMedia_CategoryOther();
	if ([kind isEqualToString:@"messageDocument"])
		return TGStr_Message_File();
	if ([kind isEqualToString:@"messageLocation"])
		return TGStr_Map_Location();
	if ([kind isEqualToString:@"messageContact"])
		return TGStr_Attachment_Contact();
	if ([kind isEqualToString:@"messagePoll"])
		return TGStr_AttachmentMenu_Poll();
	return TGMessageKindLabel(kind);
}

NSString *TGStoryMessageStamp(TGMessagePresentation *m) {
	double when = [m.date isKindOfClass:NSNumber.class] ? [m.date doubleValue] : 0;
	if (when <= 0)
		return @"";
	return [TGDateUtils stringForFullDateAndTime:(int)when];
}
