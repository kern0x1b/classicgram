#import "TGPrivacySettings.h"
#import "TGPrivacySettingTitle.h"

@implementation TGPrivacySettings

+ (NSArray *)privacySettingNames {
	return [NSArray arrayWithObjects:
			@"ShowStatus",
		@"ShowProfilePhoto",
		@"ShowBio",
		@"ShowBirthdate",
		@"ShowPhoneNumber",
		@"ShowProfileAudio",
		@"ShowLinkInForwardedMessages",
		@"AllowChatInvites",
		@"AllowCalls",
		@"AllowPeerToPeerCalls",
		@"AllowPrivateVoiceAndVideoNoteMessages",
		@"AllowFindingByPhoneNumber",
		@"AutosaveGifts",
		@"AllowUnpaidMessages",
		nil];
}

+ (NSString *)titleForPrivacySetting:(NSString *)setting {
	return TGPrivacySettingTitle(setting);
}

@end
