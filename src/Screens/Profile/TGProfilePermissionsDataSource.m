#import "TGProfilePermissionsDataSource.h"
#import "TGClient.h"
#import "TDLib.h"
#import "TGClient+ChatManagement.h"
#import "TGGroupService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfilePermissionsController.h"
#import "TGTableRow.h"

static NSString *TGProfilePermissionTitle(NSString *flag) {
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
	return titles[flag];
}

@interface TGProfilePermissionsDataSource ()
@property (nonatomic, strong) NSMutableDictionary *permissions;
@property (nonatomic, assign, readwrite) BOOL loaded;
@end

@implementation TGProfilePermissionsDataSource

- (instancetype)init {
	self = [super init];
	if (self)
		_permissions = [NSMutableDictionary dictionary];
	return self;
}

- (NSArray *)permissionRows {
	NSMutableArray *rows = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	for (NSString *key in [TDChatPermissions flagNames]) {
		[rows addObject:[TGTableRow switchRowWithIdentifier:key
													  title:TGProfilePermissionTitle(key)
														 on:[self.permissions[key] boolValue]
													changed:^(BOOL on) {
														weakSelf.permissions[key] = @(on);
													}]];
	}
	return rows;
}

- (void)loadWithCompletion:(void (^)(TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGGroupService permissionsForChat:self.controller.chatId
							   completion:^(TDChatPermissions *permissions, TDError *error) {
								   TGProfilePermissionsDataSource *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   if (!error) {
									   strongSelf.permissions = [[permissions flagDictionary] mutableCopy];
									   strongSelf.loaded = YES;
								   }
								   completion(error);
							   }];
}

- (void)saveWithCompletion:(void (^)(TDError *error))completion {
	[TGGroupService setPermissions:[TDChatPermissions objectWithFlags:self.permissions]
							  forChat:self.controller.chatId
						   completion:completion];
}

@end
