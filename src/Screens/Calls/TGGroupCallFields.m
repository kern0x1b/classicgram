#import "TGGroupCallFields.h"
#import "TGGroupCallInfo.h"
#import "TGIcons.h"
#import "TGStringTruncation.h"
#import "TGStrings.h"

NSString *TGGroupCallName(TGGroupCallSpeaker *speaker) {
	NSString *name = speaker.name;
	return name.length ? name : TGStr_Contacts_UnknownName();
}

NSString *TGGroupCallSubtitle(TGGroupCallSpeaker *speaker) {
	return speaker.isSpeaking ? TGStr_VoiceChat_StatusSpeaking() : @"";
}

UIImage *TGGroupCallImage(TGGroupCallSpeaker *speaker) {
	NSString *initial = TGSafeFirstCharacter(TGGroupCallName(speaker)).uppercaseString;
	return [TGIcons avatarWithInitials:initial size:36 colourId:speaker.senderId];
}
