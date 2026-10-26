#import "TGProfilePermissionsDataSource.h"
#import "TGClient.h"
#import "TGClient+ChatManagement.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfilePermissionsController.h"
#import "TGTableRow.h"

static NSString *TGProfilePermissionTitle(NSString *key) {
	static NSDictionary *titles = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		titles = @{@"sendMessages" : TGStr_Channel_AdminLog_BanSendMessages(),
			@"sendAudios" : TGStr_Channel_BanUser_PermissionSendMusic(),
			@"sendDocuments" : TGStr_Channel_BanUser_PermissionSendFile(),
			@"sendPhotos" : TGStr_Channel_BanUser_PermissionSendPhoto(),
			@"sendVideos" : TGStr_Channel_BanUser_PermissionSendVideo(),
			@"sendVideoNotes" : TGStr_Channel_BanUser_PermissionSendVideoMessage(),
			@"sendVoiceNotes" : TGStr_Channel_BanUser_PermissionSendVoiceMessage(),
			@"sendPolls" : TGStr_Channel_BanUser_PermissionSendPolls(),
			@"sendOther" : TGStr_Channel_AdminLog_BanSendStickersAndGifs(),
			@"addLinkPreviews" : TGStr_Channel_AdminLog_BanEmbedLinks(),
			@"reactToMessages" : TGStr_Channel_BanUser_PermissionSendReactions(),
			@"editTag" : TGStr_GroupPermission_EditTag(),
			@"changeInfo" : TGStr_Group_EditAdmin_PermissionChangeInfo(),
			@"inviteUsers" : TGStr_Channel_AdminLog_CanInviteUsers(),
			@"pinMessages" : TGStr_Channel_EditAdmin_PermissionPinMessages(),
			@"createTopics" : TGStr_Channel_EditAdmin_PermissionCreateTopics()};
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
