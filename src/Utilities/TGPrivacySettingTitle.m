#import "TGPrivacySettingTitle.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGPrivacySettingTitle(NSString *setting) {
	if (![setting isKindOfClass:[NSString class]] || !setting.length)
		return @"";
	NSDictionary *titles = @{
		@"ShowStatus" : TGStr_Privacy_Setting_LastSeen(),
		@"ShowProfilePhoto" : TGStr_Privacy_Setting_ProfilePhoto(),
		@"ShowBio" : TGStr_Privacy_Setting_Bio(),
		@"ShowBirthdate" : TGStr_Privacy_Setting_Birthday(),
		@"ShowPhoneNumber" : TGStr_Privacy_Setting_PhoneNumber(),
		@"ShowProfileAudio" : TGStr_Privacy_Setting_ProfileVoiceMusic(),
		@"ShowLinkInForwardedMessages" : TGStr_Privacy_Setting_ForwardedMessages(),
		@"AllowChatInvites" : TGStr_Privacy_Setting_GroupsandChannels(),
		@"AllowCalls" : TGStr_Privacy_Setting_Calls(),
		@"AllowPeerToPeerCalls" : TGStr_Privacy_Setting_PeertoPeerCalls(),
		@"AllowPrivateVoiceAndVideoNoteMessages" : TGStr_Privacy_Setting_VoiceMessages(),
		@"AllowFindingByPhoneNumber" : TGStr_Privacy_Setting_FindMebyPhone(),
		@"AutosaveGifts" : TGStr_Privacy_Setting_SaveGiftstoMyProfile(),
		@"AllowUnpaidMessages" : TGStr_Privacy_Setting_ChargeForMessages(),
	};
	return titles[setting] ?: setting;
}
