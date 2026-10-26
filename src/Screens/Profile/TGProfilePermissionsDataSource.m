#import "TGProfilePermissionsDataSource.h"
#import "TGClient.h"
#import "TGClient+ChatManagement.h"
#import "TGLocalization.h"
#import "TGProfilePermissionsController.h"
#import "TGTableRow.h"

static NSString *TGProfilePermissionTitle(NSString *key) {
	static NSDictionary *titles = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		titles = @{@"sendMessages" : TGL(@"Channel.AdminLog.BanSendMessages", @"Send Messages"),
			@"sendAudios" : TGL(@"Channel.BanUser.PermissionSendMusic", @"Send Music"),
			@"sendDocuments" : TGL(@"Channel.BanUser.PermissionSendFile", @"Send Files"),
			@"sendPhotos" : TGL(@"Channel.BanUser.PermissionSendPhoto", @"Send Photos"),
			@"sendVideos" : TGL(@"Channel.BanUser.PermissionSendVideo", @"Send Videos"),
			@"sendVideoNotes" : TGL(@"Channel.BanUser.PermissionSendVideoMessage", @"Send Video Messages"),
			@"sendVoiceNotes" : TGL(@"Channel.BanUser.PermissionSendVoiceMessage", @"Send Audio Messages"),
			@"sendPolls" : TGL(@"Channel.BanUser.PermissionSendPolls", @"Send Polls"),
			@"sendOther" : TGL(@"Channel.AdminLog.BanSendStickersAndGifs", @"Send Stickers & GIFs"),
			@"addLinkPreviews" : TGL(@"Channel.AdminLog.BanEmbedLinks", @"Embed Links"),
			@"reactToMessages" : TGL(@"Channel.BanUser.PermissionSendReactions", @"Send Reactions"),
			@"editTag" : TGL(@"GroupPermission.EditTag", @"Change Own Tag"),
			@"changeInfo" : TGL(@"Group.EditAdmin.PermissionChangeInfo", @"Change Group Info"),
			@"inviteUsers" : TGL(@"Channel.AdminLog.CanInviteUsers", @"Add Users"),
			@"pinMessages" : TGL(@"Channel.EditAdmin.PermissionPinMessages", @"Pin Messages"),
			@"createTopics" : TGL(@"Channel.EditAdmin.PermissionCreateTopics", @"Create Topics")};
	});
	return titles[key] ?: key;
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
	for (NSString *key in [TGClient permissionKeys]) {
		[rows addObject:[TGTableRow switchRowWithIdentifier:key
													  title:TGProfilePermissionTitle(key)
														 on:[self.permissions[key] boolValue]
													changed:^(BOOL on) {
														weakSelf.permissions[key] = @(on);
													}]];
	}
	return rows;
}

- (void)loadWithCompletion:(void (^)(BOOL failed))completion {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] permissionsForChat:self.controller.chatId
							   completion:^(NSDictionary *permissions, BOOL failed) {
								   TGProfilePermissionsDataSource *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   if (!failed) {
									   if ([permissions isKindOfClass:[NSDictionary class]])
										   strongSelf.permissions = [permissions mutableCopy];
									   strongSelf.loaded = YES;
								   }
								   completion(failed);
							   }];
}

- (void)saveWithCompletion:(void (^)(BOOL ok))completion {
	NSMutableDictionary *full = [NSMutableDictionary dictionary];
	for (NSString *key in [TGClient permissionKeys])
		full[key] = @([self.permissions[key] boolValue]);
	[[TGClient shared] setPermissions:full forChat:self.controller.chatId completion:completion];
}

@end
