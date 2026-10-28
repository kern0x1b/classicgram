#import "TGChatNotificationDraft.h"
#import "TDChatNotificationSettings.h"

@implementation TGChatNotificationDraft

+ (instancetype)draftFromSettings:(TDChatNotificationSettings *)settings {
	if (!settings)
		return nil;
	TGChatNotificationDraft *draft = [[TGChatNotificationDraft alloc] init];
	draft.useDefaultMuteFor = settings.useDefaultMuteFor;
	draft.muteFor = settings.muteFor;
	draft.useDefaultSound = settings.useDefaultSound;
	draft.soundId = settings.soundId;
	draft.useDefaultShowPreview = settings.useDefaultShowPreview;
	draft.showPreview = settings.showPreview;
	draft.useDefaultMuteStories = settings.useDefaultMuteStories;
	draft.muteStories = settings.muteStories;
	draft.useDefaultStorySound = settings.useDefaultStorySound;
	draft.storySoundId = settings.storySoundId;
	draft.useDefaultShowStoryPoster = settings.useDefaultShowStoryPoster;
	draft.showStoryPoster = settings.showStoryPoster;
	draft.useDefaultDisablePinnedMessageNotifications = settings.useDefaultDisablePinnedMessageNotifications;
	draft.disablePinnedMessageNotifications = settings.disablePinnedMessageNotifications;
	draft.useDefaultDisableMentionNotifications = settings.useDefaultDisableMentionNotifications;
	draft.disableMentionNotifications = settings.disableMentionNotifications;
	return draft;
}

+ (TDChatNotificationSettings *)resetSettings {
	return [[TDChatNotificationSettings alloc] initWithUseDefaultMuteFor:YES
		muteFor:0
		useDefaultSound:YES
		soundId:0
		useDefaultShowPreview:YES
		showPreview:YES
		useDefaultMuteStories:YES
		muteStories:NO
		useDefaultStorySound:YES
		storySoundId:0
		useDefaultShowStoryPoster:YES
		showStoryPoster:NO
		useDefaultDisablePinnedMessageNotifications:YES
		disablePinnedMessageNotifications:NO
		useDefaultDisableMentionNotifications:YES
		disableMentionNotifications:NO];
}

- (BOOL)muted {
	return self.muteFor > 0;
}

- (BOOL)usesDefaultMuteAndPreview {
	return self.useDefaultMuteFor && self.useDefaultShowPreview;
}

- (TDChatNotificationSettings *)settings {
	return [[TDChatNotificationSettings alloc] initWithUseDefaultMuteFor:self.useDefaultMuteFor
		muteFor:self.muteFor
		useDefaultSound:self.useDefaultSound
		soundId:self.soundId
		useDefaultShowPreview:self.useDefaultShowPreview
		showPreview:self.showPreview
		useDefaultMuteStories:self.useDefaultMuteStories
		muteStories:self.muteStories
		useDefaultStorySound:self.useDefaultStorySound
		storySoundId:self.storySoundId
		useDefaultShowStoryPoster:self.useDefaultShowStoryPoster
		showStoryPoster:self.showStoryPoster
		useDefaultDisablePinnedMessageNotifications:self.useDefaultDisablePinnedMessageNotifications
		disablePinnedMessageNotifications:self.disablePinnedMessageNotifications
		useDefaultDisableMentionNotifications:self.useDefaultDisableMentionNotifications
		disableMentionNotifications:self.disableMentionNotifications];
}

@end
