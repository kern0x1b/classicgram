#import "TGScopeNotificationDraft.h"
#import "TDScopeNotificationSettings.h"

@implementation TGScopeNotificationDraft

+ (instancetype)draftFromSettings:(TDScopeNotificationSettings *)settings {
	if (!settings)
		return nil;
	TGScopeNotificationDraft *draft = [[TGScopeNotificationDraft alloc] init];
	draft.muteFor = settings.muteFor;
	draft.soundId = settings.soundId;
	draft.showPreview = settings.showPreview;
	draft.useDefaultMuteStories = settings.useDefaultMuteStories;
	draft.muteStories = settings.muteStories;
	draft.storySoundId = settings.storySoundId;
	draft.showStoryPoster = settings.showStoryPoster;
	draft.disablePinnedMessageNotifications = settings.disablePinnedMessageNotifications;
	draft.disableMentionNotifications = settings.disableMentionNotifications;
	return draft;
}

- (BOOL)muted {
	return self.muteFor > 0;
}

- (TDScopeNotificationSettings *)settings {
	return [[TDScopeNotificationSettings alloc] initWithMuteFor:self.muteFor
		soundId:self.soundId
		showPreview:self.showPreview
		useDefaultMuteStories:self.useDefaultMuteStories
		muteStories:self.muteStories
		storySoundId:self.storySoundId
		showStoryPoster:self.showStoryPoster
		disablePinnedMessageNotifications:self.disablePinnedMessageNotifications
		disableMentionNotifications:self.disableMentionNotifications];
}

@end
