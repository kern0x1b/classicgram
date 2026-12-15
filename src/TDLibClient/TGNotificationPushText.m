#import "TGNotificationPushText.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGServiceLine.h"
#import "TDLib.h"

int32_t TGNotificationForumTopicId(TDNotification *notification) {
	TDNotificationType *type = notification.type;
	if (type.kind != TDNotificationTypeKindNotificationTypeNewMessage)
		return 0;
	TDMessageTopic *topic = ((TDNotificationTypeNewMessage *) type).message.topicId;
	if (topic.kind != TDMessageTopicKindMessageTopicForum)
		return 0;
	return ((TDMessageTopicForum *) topic).forumTopicId;
}

static NSString *TGPushActorOrSomeone(NSString *actor) {
	if (actor.length)
		return actor;
	return TGStr_Premium_GiftedTitle_Someone();
}

static NSString *TGPushActorOrUnknownUser(NSString *actor) {
	if (actor.length)
		return actor;
	return TGStr_Notification_UnknownUserListLowercase();
}

static NSString *TGPushPipeFragment(NSString *localized) {
	NSRange bar = [localized rangeOfString:@"|"];
	if (bar.location == NSNotFound)
		return localized;
	return [localized substringFromIndex:bar.location + 1];
}

static NSString *TGPushDistanceText(int32_t metres) {
	if (metres >= 1000)
		return [NSString stringWithFormat:@"%.1f km", metres / 1000.0];
	return [NSString stringWithFormat:@"%ld m", (long) metres];
}

static BOOL TGPushContentIsPinned(TDPushMessageContent *content) {
	switch (content.kind) {
		case TDPushMessageContentKindPushMessageContentAnimation:
			return ((TDPushMessageContentAnimation *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentAudio:
			return ((TDPushMessageContentAudio *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentChecklist:
			return ((TDPushMessageContentChecklist *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentContact:
			return ((TDPushMessageContentContact *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentDocument:
			return ((TDPushMessageContentDocument *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentGame:
			return ((TDPushMessageContentGame *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentGameScore:
			return ((TDPushMessageContentGameScore *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentGiveaway:
			return ((TDPushMessageContentGiveaway *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentHidden:
			return ((TDPushMessageContentHidden *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentInvoice:
			return ((TDPushMessageContentInvoice *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentLocation:
			return ((TDPushMessageContentLocation *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentPaidMedia:
			return ((TDPushMessageContentPaidMedia *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentPhoto:
			return ((TDPushMessageContentPhoto *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentPoll:
			return ((TDPushMessageContentPoll *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentSticker:
			return ((TDPushMessageContentSticker *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentStory:
			return ((TDPushMessageContentStory *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentText:
			return ((TDPushMessageContentText *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentVideo:
			return ((TDPushMessageContentVideo *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentVideoNote:
			return ((TDPushMessageContentVideoNote *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentVoiceNote:
			return ((TDPushMessageContentVoiceNote *) content).isPinned;
		case TDPushMessageContentKindPushMessageContentContactRegistered:
		case TDPushMessageContentKindPushMessageContentPremiumGiftCode:
		case TDPushMessageContentKindPushMessageContentGift:
		case TDPushMessageContentKindPushMessageContentUpgradedGift:
		case TDPushMessageContentKindPushMessageContentScreenshotTaken:
		case TDPushMessageContentKindPushMessageContentBasicGroupChatCreate:
		case TDPushMessageContentKindPushMessageContentVideoChatStarted:
		case TDPushMessageContentKindPushMessageContentVideoChatEnded:
		case TDPushMessageContentKindPushMessageContentInviteVideoChatParticipants:
		case TDPushMessageContentKindPushMessageContentChatAddMembers:
		case TDPushMessageContentKindPushMessageContentChatChangePhoto:
		case TDPushMessageContentKindPushMessageContentChatChangeTitle:
		case TDPushMessageContentKindPushMessageContentChatSetBackground:
		case TDPushMessageContentKindPushMessageContentChatSetTheme:
		case TDPushMessageContentKindPushMessageContentChatDeleteMember:
		case TDPushMessageContentKindPushMessageContentChatJoinByLink:
		case TDPushMessageContentKindPushMessageContentChatJoinByRequest:
		case TDPushMessageContentKindPushMessageContentRecurringPayment:
		case TDPushMessageContentKindPushMessageContentSuggestProfilePhoto:
		case TDPushMessageContentKindPushMessageContentSuggestBirthdate:
		case TDPushMessageContentKindPushMessageContentProximityAlertTriggered:
		case TDPushMessageContentKindPushMessageContentChecklistTasksAdded:
		case TDPushMessageContentKindPushMessageContentChecklistTasksDone:
		case TDPushMessageContentKindPushMessageContentPollOptionAdded:
		case TDPushMessageContentKindPushMessageContentMessageForwards:
		case TDPushMessageContentKindPushMessageContentMediaAlbum:
		case TDPushMessageContentKindPushMessageContentTonConnectRequest:
		case TDPushMessageContentKindPushMessageContentTonWalletTransfer:
		case TDPushMessageContentKindUnknown:
			return NO;
	}
}

static NSString *TGPushPinnedDescriptor(TDPushMessageContent *content) {
	switch (content.kind) {
		case TDPushMessageContentKindPushMessageContentPhoto:
			return TGPinnedDescriptorForContentKind(TDMessageContentKindMessagePhoto);
		case TDPushMessageContentKindPushMessageContentVideo:
			return TGPinnedDescriptorForContentKind(TDMessageContentKindMessageVideo);
		case TDPushMessageContentKindPushMessageContentAnimation:
			return TGPinnedDescriptorForContentKind(TDMessageContentKindMessageAnimation);
		case TDPushMessageContentKindPushMessageContentVoiceNote:
			return TGPinnedDescriptorForContentKind(TDMessageContentKindMessageVoiceNote);
		case TDPushMessageContentKindPushMessageContentVideoNote:
			return TGPinnedDescriptorForContentKind(TDMessageContentKindMessageVideoNote);
		case TDPushMessageContentKindPushMessageContentAudio:
			return TGPinnedDescriptorForContentKind(TDMessageContentKindMessageAudio);
		case TDPushMessageContentKindPushMessageContentDocument:
			return TGPinnedDescriptorForContentKind(TDMessageContentKindMessageDocument);
		case TDPushMessageContentKindPushMessageContentSticker:
			return TGPinnedDescriptorForContentKind(TDMessageContentKindMessageSticker);
		case TDPushMessageContentKindPushMessageContentContact:
			return TGPinnedDescriptorForContentKind(TDMessageContentKindMessageContact);
		case TDPushMessageContentKindPushMessageContentLocation:
			return TGPinnedDescriptorForContentKind(TDMessageContentKindMessageLocation);
		case TDPushMessageContentKindPushMessageContentPoll:
			return TGPinnedDescriptorForContentKind(TDMessageContentKindMessagePoll);
		case TDPushMessageContentKindPushMessageContentGame:
			return TGPinnedDescriptorForContentKind(TDMessageContentKindMessageGame);
		case TDPushMessageContentKindPushMessageContentChecklist:
			return TGPinnedDescriptorForContentKind(TDMessageContentKindMessageChecklist);
		case TDPushMessageContentKindPushMessageContentHidden:
		case TDPushMessageContentKindPushMessageContentContactRegistered:
		case TDPushMessageContentKindPushMessageContentGameScore:
		case TDPushMessageContentKindPushMessageContentInvoice:
		case TDPushMessageContentKindPushMessageContentPaidMedia:
		case TDPushMessageContentKindPushMessageContentPremiumGiftCode:
		case TDPushMessageContentKindPushMessageContentGiveaway:
		case TDPushMessageContentKindPushMessageContentGift:
		case TDPushMessageContentKindPushMessageContentUpgradedGift:
		case TDPushMessageContentKindPushMessageContentScreenshotTaken:
		case TDPushMessageContentKindPushMessageContentStory:
		case TDPushMessageContentKindPushMessageContentText:
		case TDPushMessageContentKindPushMessageContentBasicGroupChatCreate:
		case TDPushMessageContentKindPushMessageContentVideoChatStarted:
		case TDPushMessageContentKindPushMessageContentVideoChatEnded:
		case TDPushMessageContentKindPushMessageContentInviteVideoChatParticipants:
		case TDPushMessageContentKindPushMessageContentChatAddMembers:
		case TDPushMessageContentKindPushMessageContentChatChangePhoto:
		case TDPushMessageContentKindPushMessageContentChatChangeTitle:
		case TDPushMessageContentKindPushMessageContentChatSetBackground:
		case TDPushMessageContentKindPushMessageContentChatSetTheme:
		case TDPushMessageContentKindPushMessageContentChatDeleteMember:
		case TDPushMessageContentKindPushMessageContentChatJoinByLink:
		case TDPushMessageContentKindPushMessageContentChatJoinByRequest:
		case TDPushMessageContentKindPushMessageContentRecurringPayment:
		case TDPushMessageContentKindPushMessageContentSuggestProfilePhoto:
		case TDPushMessageContentKindPushMessageContentSuggestBirthdate:
		case TDPushMessageContentKindPushMessageContentProximityAlertTriggered:
		case TDPushMessageContentKindPushMessageContentChecklistTasksAdded:
		case TDPushMessageContentKindPushMessageContentChecklistTasksDone:
		case TDPushMessageContentKindPushMessageContentPollOptionAdded:
		case TDPushMessageContentKindPushMessageContentMessageForwards:
		case TDPushMessageContentKindPushMessageContentMediaAlbum:
		case TDPushMessageContentKindPushMessageContentTonConnectRequest:
		case TDPushMessageContentKindPushMessageContentTonWalletTransfer:
		case TDPushMessageContentKindUnknown:
			return nil;
	}
}

static NSString *TGPushPinnedNotice(TDPushMessageContent *content, NSString *actorName) {
	NSString *actor = TGPushActorOrSomeone(actorName);
	NSString *descriptor = TGPushPinnedDescriptor(content);
	if (!descriptor.length && content.kind == TDPushMessageContentKindPushMessageContentText) {
		NSString *text = ((TDPushMessageContentText *) content).text;
		if (text.length)
			descriptor = [NSString stringWithFormat:@"\"%@\"", text];
		else
			descriptor = TGStr_Chat_PinnedDescriptor_Message();
	}
	if (descriptor.length)
		return TGComposePinnedNotice(actor, descriptor);
	return TGStr_Message_PinnedGenericMessage(actor);
}

static NSString *TGPushExtraLineText(TDPushMessageContent *content, NSString *actorName) {
	NSString *actor = TGPushActorOrUnknownUser(actorName);
	switch (content.kind) {
		case TDPushMessageContentKindPushMessageContentHidden:
			return TGStr_PUSH_LOCKED_MESSAGE(@"");
		case TDPushMessageContentKindPushMessageContentPaidMedia: {
			TDPushMessageContentPaidMedia *paid = (TDPushMessageContentPaidMedia *) content;
			return TGStr_Notification_PaidPost(actor, TGStr_Notification_StarsCount(paid.starCount));
		}
		case TDPushMessageContentKindPushMessageContentPremiumGiftCode: {
			TDPushMessageContentPremiumGiftCode *gift = (TDPushMessageContentPremiumGiftCode *) content;
			return TGStr_Notification_PremiumGift_Sent(actor, TGStr_MessageTimer_Months(gift.monthCount));
		}
		case TDPushMessageContentKindPushMessageContentGiveaway:
			return TGStr_Notification_GiveawayStarted(actor);
		case TDPushMessageContentKindPushMessageContentGift: {
			TDPushMessageContentGift *gift = (TDPushMessageContentGift *) content;
			if (gift.starCount > 0)
				return TGStr_Notification_StarsGift_Sent(actor, TGStr_Notification_StarsCount(gift.starCount));
			return TGStr_Notification_Gift_Sent(actor);
		}
		case TDPushMessageContentKindPushMessageContentUpgradedGift: {
			TDPushMessageContentUpgradedGift *gift = (TDPushMessageContentUpgradedGift *) content;
			if (gift.isUpgrade)
				return TGStr_Notification_StarsGift_Upgrade(actor);
			return TGStr_Notification_Gift_Sent(actor);
		}
		case TDPushMessageContentKindPushMessageContentStory: {
			TDPushMessageContentStory *story = (TDPushMessageContentStory *) content;
			if (story.isMention)
				return TGStr_Notification_StoryMention(actor);
			return TGStr_Notification_StoryShared(actor);
		}
		case TDPushMessageContentKindPushMessageContentInviteVideoChatParticipants: {
			TDPushMessageContentInviteVideoChatParticipants *invite = (TDPushMessageContentInviteVideoChatParticipants *) content;
			if (invite.isCurrentUser)
				return TGStr_Notification_VideoChatInvitedYou(actor);
			return TGStr_Notification_VideoChatInvitedOthers(actor);
		}
		case TDPushMessageContentKindPushMessageContentChatSetBackground: {
			TDPushMessageContentChatSetBackground *background = (TDPushMessageContentChatSetBackground *) content;
			if (background.isSame)
				return TGStr_Notification_SameWallpaper(actor);
			return TGStr_Notification_ChangedWallpaper(actor);
		}
		case TDPushMessageContentKindPushMessageContentChatSetTheme: {
			NSString *theme = ((TDPushMessageContentChatSetTheme *) content).name;
			if (!theme.length)
				return TGStr_Notification_DisabledTheme(actor);
			return TGStr_Notification_ChangedTheme(actor, theme);
		}
		case TDPushMessageContentKindPushMessageContentRecurringPayment:
			return TGStr_Notification_RecurringPayment(((TDPushMessageContentRecurringPayment *) content).amount);
		case TDPushMessageContentKindPushMessageContentSuggestProfilePhoto:
			return TGStr_Notification_SuggestedProfilePhoto();
		case TDPushMessageContentKindPushMessageContentSuggestBirthdate:
			return TGStr_Notification_SuggestBirthdate();
		case TDPushMessageContentKindPushMessageContentProximityAlertTriggered: {
			TDPushMessageContentProximityAlertTriggered *alert = (TDPushMessageContentProximityAlertTriggered *) content;
			return TGStr_Notification_ProximityReachedYou(actor, TGPushDistanceText(alert.distance));
		}
		case TDPushMessageContentKindPushMessageContentChecklistTasksAdded:
			return TGStr_Notification_ChecklistTasksAdded(actor, TGStr_Notification_TodoTasks(((TDPushMessageContentChecklistTasksAdded *) content).taskCount));
		case TDPushMessageContentKindPushMessageContentChecklistTasksDone:
			return TGStr_Notification_TodoMultipleCompleted(actor, TGStr_Notification_TodoTasks(((TDPushMessageContentChecklistTasksDone *) content).taskCount));
		case TDPushMessageContentKindPushMessageContentPollOptionAdded:
			return TGStr_Notification_PollAddedOption(actor, ((TDPushMessageContentPollOptionAdded *) content).text);
		case TDPushMessageContentKindPushMessageContentAnimation:
		case TDPushMessageContentKindPushMessageContentAudio:
		case TDPushMessageContentKindPushMessageContentContact:
		case TDPushMessageContentKindPushMessageContentContactRegistered:
		case TDPushMessageContentKindPushMessageContentDocument:
		case TDPushMessageContentKindPushMessageContentGame:
		case TDPushMessageContentKindPushMessageContentGameScore:
		case TDPushMessageContentKindPushMessageContentInvoice:
		case TDPushMessageContentKindPushMessageContentLocation:
		case TDPushMessageContentKindPushMessageContentPhoto:
		case TDPushMessageContentKindPushMessageContentPoll:
		case TDPushMessageContentKindPushMessageContentScreenshotTaken:
		case TDPushMessageContentKindPushMessageContentSticker:
		case TDPushMessageContentKindPushMessageContentText:
		case TDPushMessageContentKindPushMessageContentChecklist:
		case TDPushMessageContentKindPushMessageContentVideo:
		case TDPushMessageContentKindPushMessageContentVideoNote:
		case TDPushMessageContentKindPushMessageContentVoiceNote:
		case TDPushMessageContentKindPushMessageContentBasicGroupChatCreate:
		case TDPushMessageContentKindPushMessageContentVideoChatStarted:
		case TDPushMessageContentKindPushMessageContentVideoChatEnded:
		case TDPushMessageContentKindPushMessageContentChatAddMembers:
		case TDPushMessageContentKindPushMessageContentChatChangePhoto:
		case TDPushMessageContentKindPushMessageContentChatChangeTitle:
		case TDPushMessageContentKindPushMessageContentChatDeleteMember:
		case TDPushMessageContentKindPushMessageContentChatJoinByLink:
		case TDPushMessageContentKindPushMessageContentChatJoinByRequest:
		case TDPushMessageContentKindPushMessageContentMessageForwards:
		case TDPushMessageContentKindPushMessageContentMediaAlbum:
		case TDPushMessageContentKindPushMessageContentTonConnectRequest:
		case TDPushMessageContentKindPushMessageContentTonWalletTransfer:
		case TDPushMessageContentKindUnknown:
			return nil;
	}
}

NSString *TGPushNotificationText(TDPushMessageContent *content, NSString *actorName) {
	if (TGPushContentIsPinned(content))
		return TGPushPinnedNotice(content, actorName);

	NSString *actor = TGPushActorOrSomeone(actorName);
	switch (content.kind) {
		case TDPushMessageContentKindPushMessageContentText:
			return ((TDPushMessageContentText *) content).text;
		case TDPushMessageContentKindPushMessageContentPhoto: {
			TDPushMessageContentPhoto *photo = (TDPushMessageContentPhoto *) content;
			if (photo.isSecret)
				return TGStr_SecretImage_Title();
			if (photo.caption.length)
				return photo.caption;
			return TGStr_Message_Photo();
		}
		case TDPushMessageContentKindPushMessageContentVideo: {
			TDPushMessageContentVideo *video = (TDPushMessageContentVideo *) content;
			if (video.isSecret)
				return TGStr_SecretVideo_Title();
			if (video.caption.length)
				return video.caption;
			return TGStr_Message_Video();
		}
		case TDPushMessageContentKindPushMessageContentAnimation: {
			NSString *caption = ((TDPushMessageContentAnimation *) content).caption;
			if (caption.length)
				return caption;
			return TGStr_Message_Animation();
		}
		case TDPushMessageContentKindPushMessageContentVoiceNote:
			return TGStr_Message_Audio();
		case TDPushMessageContentKindPushMessageContentVideoNote:
			return TGStr_Message_VideoMessage();
		case TDPushMessageContentKindPushMessageContentAudio:
			return TGStr_SharedMedia_CategoryOther();
		case TDPushMessageContentKindPushMessageContentDocument:
			return TGStr_Message_File();
		case TDPushMessageContentKindPushMessageContentSticker: {
			NSString *emoji = ((TDPushMessageContentSticker *) content).emoji;
			if (emoji.length)
				return TGStr_Message_StickerText(emoji);
			return TGStr_Message_Sticker();
		}
		case TDPushMessageContentKindPushMessageContentContact: {
			NSString *name = ((TDPushMessageContentContact *) content).name;
			if (name.length)
				return name;
			return TGStr_Message_Contact();
		}
		case TDPushMessageContentKindPushMessageContentContactRegistered:
			return TGPushPipeFragment(TGStr_PUSH_CONTACT_JOINED(actor));
		case TDPushMessageContentKindPushMessageContentLocation:
			if (((TDPushMessageContentLocation *) content).isLive)
				return TGStr_Message_LiveLocation();
			return TGStr_Message_Location();
		case TDPushMessageContentKindPushMessageContentPoll: {
			NSString *question = ((TDPushMessageContentPoll *) content).question;
			if (question.length)
				return question;
			return TGStr_Watch_Message_Poll();
		}
		case TDPushMessageContentKindPushMessageContentGame: {
			NSString *title = ((TDPushMessageContentGame *) content).title;
			if (title.length)
				return title;
			return TGStr_Message_Game();
		}
		case TDPushMessageContentKindPushMessageContentGameScore:
			return TGStr_Notification_GameScore(actor, (long) ((TDPushMessageContentGameScore *) content).score);
		case TDPushMessageContentKindPushMessageContentInvoice: {
			NSString *price = ((TDPushMessageContentInvoice *) content).price;
			if (price.length)
				return price;
			return TGStr_Watch_Message_Invoice();
		}
		case TDPushMessageContentKindPushMessageContentScreenshotTaken:
			return TGStr_Notification_SecretChatMessageScreenshot(actor);
		case TDPushMessageContentKindPushMessageContentChatAddMembers: {
			TDPushMessageContentChatAddMembers *add = (TDPushMessageContentChatAddMembers *) content;
			if (add.isReturned)
				return TGStr_Notification_JoinedChat(actor);
			NSString *name = add.memberName;
			if (!name.length)
				name = TGStr_Notification_UnknownUserListLowercase();
			return TGStr_Notification_Invited(actor, name);
		}
		case TDPushMessageContentKindPushMessageContentChatDeleteMember: {
			TDPushMessageContentChatDeleteMember *remove = (TDPushMessageContentChatDeleteMember *) content;
			if (remove.isLeft)
				return TGStr_Notification_LeftChat(actor);
			NSString *name = remove.memberName;
			if (!name.length)
				name = TGStr_Notification_UnknownUserListLowercase();
			return TGStr_Notification_Kicked(actor, name);
		}
		case TDPushMessageContentKindPushMessageContentChatChangeTitle:
			return TGStr_Notification_ChangedGroupName(actor, ((TDPushMessageContentChatChangeTitle *) content).title);
		case TDPushMessageContentKindPushMessageContentChatChangePhoto:
			return TGStr_Notification_ChangedGroupPhoto(actor);
		case TDPushMessageContentKindPushMessageContentChatJoinByLink:
			return TGStr_Notification_JoinedGroupByLink(actor);
		case TDPushMessageContentKindPushMessageContentChatJoinByRequest:
			return TGStr_Notification_JoinedGroupByRequest(actor);
		case TDPushMessageContentKindPushMessageContentBasicGroupChatCreate:
			return TGStr_Notification_CreatedChat(actor);
		case TDPushMessageContentKindPushMessageContentVideoChatStarted:
			return TGStr_Notification_VoiceChatStarted(actor);
		case TDPushMessageContentKindPushMessageContentVideoChatEnded:
			return TGPushPipeFragment(TGStr_PUSH_CHAT_VOICECHAT_END(actor, @""));
		case TDPushMessageContentKindPushMessageContentMessageForwards:
			return TGStr_PUSH_MESSAGE_FWDS_TEXT(((TDPushMessageContentMessageForwards *) content).totalCount);
		case TDPushMessageContentKindPushMessageContentMediaAlbum: {
			TDPushMessageContentMediaAlbum *album = (TDPushMessageContentMediaAlbum *) content;
			if (album.hasPhotos)
				return TGStr_PUSH_MESSAGE_PHOTOS_TEXT(album.totalCount);
			if (album.hasVideos)
				return TGStr_PUSH_MESSAGE_VIDEOS_TEXT(album.totalCount);
			return TGStr_PUSH_MESSAGE_FILES_TEXT(album.totalCount);
		}
		case TDPushMessageContentKindPushMessageContentHidden:
		case TDPushMessageContentKindPushMessageContentPaidMedia:
		case TDPushMessageContentKindPushMessageContentPremiumGiftCode:
		case TDPushMessageContentKindPushMessageContentGiveaway:
		case TDPushMessageContentKindPushMessageContentGift:
		case TDPushMessageContentKindPushMessageContentUpgradedGift:
		case TDPushMessageContentKindPushMessageContentStory:
		case TDPushMessageContentKindPushMessageContentChecklist:
		case TDPushMessageContentKindPushMessageContentInviteVideoChatParticipants:
		case TDPushMessageContentKindPushMessageContentChatSetBackground:
		case TDPushMessageContentKindPushMessageContentChatSetTheme:
		case TDPushMessageContentKindPushMessageContentRecurringPayment:
		case TDPushMessageContentKindPushMessageContentSuggestProfilePhoto:
		case TDPushMessageContentKindPushMessageContentSuggestBirthdate:
		case TDPushMessageContentKindPushMessageContentProximityAlertTriggered:
		case TDPushMessageContentKindPushMessageContentChecklistTasksAdded:
		case TDPushMessageContentKindPushMessageContentChecklistTasksDone:
		case TDPushMessageContentKindPushMessageContentPollOptionAdded:
		case TDPushMessageContentKindPushMessageContentTonConnectRequest:
		case TDPushMessageContentKindPushMessageContentTonWalletTransfer:
		case TDPushMessageContentKindUnknown:
			break;
	}

	NSString *extra = TGPushExtraLineText(content, actorName);
	if (extra.length)
		return extra;
	return TGStr_PUSH_LOCKED_MESSAGE(@"");
}

BOOL TGPushNotificationIsSelfNarrating(TDPushMessageContent *content) {
	if (TGPushContentIsPinned(content))
		return YES;
	switch (content.kind) {
		case TDPushMessageContentKindPushMessageContentChatAddMembers:
		case TDPushMessageContentKindPushMessageContentChatDeleteMember:
		case TDPushMessageContentKindPushMessageContentChatChangeTitle:
		case TDPushMessageContentKindPushMessageContentChatChangePhoto:
		case TDPushMessageContentKindPushMessageContentChatJoinByLink:
		case TDPushMessageContentKindPushMessageContentChatJoinByRequest:
		case TDPushMessageContentKindPushMessageContentBasicGroupChatCreate:
		case TDPushMessageContentKindPushMessageContentVideoChatStarted:
		case TDPushMessageContentKindPushMessageContentVideoChatEnded:
		case TDPushMessageContentKindPushMessageContentScreenshotTaken:
		case TDPushMessageContentKindPushMessageContentGameScore:
		case TDPushMessageContentKindPushMessageContentHidden:
		case TDPushMessageContentKindPushMessageContentPaidMedia:
		case TDPushMessageContentKindPushMessageContentPremiumGiftCode:
		case TDPushMessageContentKindPushMessageContentGiveaway:
		case TDPushMessageContentKindPushMessageContentGift:
		case TDPushMessageContentKindPushMessageContentUpgradedGift:
		case TDPushMessageContentKindPushMessageContentStory:
		case TDPushMessageContentKindPushMessageContentInviteVideoChatParticipants:
		case TDPushMessageContentKindPushMessageContentChatSetBackground:
		case TDPushMessageContentKindPushMessageContentChatSetTheme:
		case TDPushMessageContentKindPushMessageContentRecurringPayment:
		case TDPushMessageContentKindPushMessageContentProximityAlertTriggered:
		case TDPushMessageContentKindPushMessageContentChecklistTasksAdded:
		case TDPushMessageContentKindPushMessageContentChecklistTasksDone:
		case TDPushMessageContentKindPushMessageContentPollOptionAdded:
			return YES;
		case TDPushMessageContentKindPushMessageContentAnimation:
		case TDPushMessageContentKindPushMessageContentAudio:
		case TDPushMessageContentKindPushMessageContentContact:
		case TDPushMessageContentKindPushMessageContentContactRegistered:
		case TDPushMessageContentKindPushMessageContentDocument:
		case TDPushMessageContentKindPushMessageContentGame:
		case TDPushMessageContentKindPushMessageContentInvoice:
		case TDPushMessageContentKindPushMessageContentLocation:
		case TDPushMessageContentKindPushMessageContentPhoto:
		case TDPushMessageContentKindPushMessageContentPoll:
		case TDPushMessageContentKindPushMessageContentSticker:
		case TDPushMessageContentKindPushMessageContentText:
		case TDPushMessageContentKindPushMessageContentChecklist:
		case TDPushMessageContentKindPushMessageContentVideo:
		case TDPushMessageContentKindPushMessageContentVideoNote:
		case TDPushMessageContentKindPushMessageContentVoiceNote:
		case TDPushMessageContentKindPushMessageContentSuggestProfilePhoto:
		case TDPushMessageContentKindPushMessageContentSuggestBirthdate:
		case TDPushMessageContentKindPushMessageContentMessageForwards:
		case TDPushMessageContentKindPushMessageContentMediaAlbum:
		case TDPushMessageContentKindPushMessageContentTonConnectRequest:
		case TDPushMessageContentKindPushMessageContentTonWalletTransfer:
		case TDPushMessageContentKindUnknown:
			return NO;
	}
}
