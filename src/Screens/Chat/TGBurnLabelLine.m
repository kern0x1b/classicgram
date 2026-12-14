#import "TGBurnLabelLine.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGBurnLabelLineForKind(TDMessageContentKind kind, BOOL outgoing, NSInteger destructTimer) {
	NSString *noun = TGStr_Message_Photo();
	if (kind == TDMessageContentKindMessageVideo)
		noun = TGStr_Message_Video();
	else if (kind == TDMessageContentKindMessageVideoNote)
		noun = TGStr_Message_VideoMessage();
	else if (kind == TDMessageContentKindMessageVoiceNote)
		noun = TGStr_Message_VoiceMessage();

	if (destructTimer > 0)
		return TGStr_Chat_BurnsOnOpeningTimerFormat(noun, (long)destructTimer);
	if (outgoing)
		return TGStr_Chat_BurnsOnOpeningOnceFormat(noun);
	return TGStr_Chat_BurnsOnOpeningTapFormat(noun);
}
