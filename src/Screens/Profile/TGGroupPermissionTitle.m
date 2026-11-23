#import "TGGroupPermissionTitle.h"
#import "TGStrings.h"

NSString *TGGroupPermissionTitle(id flag) {
	static NSDictionary *titles = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		titles = @{@"can_send_basic_messages" : TGStr_Channel_AdminLog_BanSendMessages(),
			@"can_send_audios" : TGStr_Channel_BanUser_PermissionSendMusic(),
			@"can_send_documents" : TGStr_Channel_BanUser_PermissionSendFile(),
			@"can_send_photos" : TGStr_Channel_BanUser_PermissionSendPhoto(),
			@"can_send_videos" : TGStr_Channel_BanUser_PermissionSendVideo(),
			@"can_send_video_notes" : TGStr_Channel_BanUser_PermissionSendVideoMessage(),
			@"can_send_voice_notes" : TGStr_Channel_BanUser_PermissionSendVoiceMessage(),
			@"can_send_polls" : TGStr_Channel_BanUser_PermissionSendPolls(),
			@"can_send_other_messages" : TGStr_Channel_AdminLog_BanSendStickersAndGifs(),
			@"can_add_link_previews" : TGStr_Channel_AdminLog_BanEmbedLinks(),
			@"can_react_to_messages" : TGStr_Channel_BanUser_PermissionSendReactions(),
			@"can_edit_tag" : TGStr_GroupPermission_EditTag(),
			@"can_change_info" : TGStr_Group_EditAdmin_PermissionChangeInfo(),
			@"can_invite_users" : TGStr_Channel_AdminLog_CanInviteUsers(),
			@"can_pin_messages" : TGStr_Channel_EditAdmin_PermissionPinMessages(),
			@"can_create_topics" : TGStr_Channel_EditAdmin_PermissionCreateTopics()};
	});
	return flag ? titles[flag] : nil;
}

NSString *TGGroupPermissionKey(NSString *key) {
	return key;
}
