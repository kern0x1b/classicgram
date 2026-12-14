#import "TDError.h"
#import "TDLib.h"
#import "TGMemberRightsViewController.h"
#import "TGMemberRightsListBridge.h"
#import "TGMemberRightsModels.h"
#import "TGMemberRightsFields.h"
#import "TGTableSection.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Groups.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGActionSheet.h"
#import "TGGroupMembersViewControllerInternal.h"

@interface TGMemberRightsViewController () <TGMemberRightsListHandler, UIActionSheetDelegate> {
	int64_t _chatId;
	int64_t _userId;
	BOOL _restricting;
	BOOL _defaults;
	BOOL _banning;
	BOOL _customTitleEdited;
}

@property (nonatomic, strong) NSString *memberName;
@property (nonatomic, strong) NSArray<NSNumber *> *flags;
@property (nonatomic, strong) TDChatPermissions *permissions;
@property (nonatomic, strong) TDChatAdministratorRights *adminRights;
@property (nonatomic, assign) NSInteger untilDate;
@property (nonatomic, assign) BOOL editable;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;
@property (nonatomic, strong) NSString *rankTitle;
@property (nonatomic, strong) TGMemberRightsListBridge *list;

- (NSArray *)rightRows;
- (void)refreshModels;

@end

@implementation TGMemberRightsViewController

- (id)initWithChatId:(int64_t)chatId userId:(int64_t)userId
				name:(NSString *)name
		 restricting:(BOOL)restricting {
	TGMemberRightsListBridge *list = [[TGMemberRightsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;

	_chatId = chatId;
	_userId = userId;
	_restricting = restricting;
	self.memberName = name.length ? name : TGStr_GroupMembers_FallbackName();
	self.flags = @[];
	return self;
}

- (id)initWithDefaultPermissionsOfChat:(int64_t)chatId {
	self = [self initWithChatId:chatId userId:0 name:nil restricting:YES];
	if (!self)
		return nil;
	_defaults = YES;
	return self;
}

- (id)initForBanningWithChatId:(int64_t)chatId userId:(int64_t)userId name:(NSString *)name {
	self = [self initWithChatId:chatId userId:userId name:name restricting:NO];
	if (!self)
		return nil;
	_banning = YES;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadCurrentState];
}

- (TDChatAdministratorRights *)defaultAdminRights {
	return [[TDChatAdministratorRights alloc] initWithCanManageChat:YES canChangeInfo:YES canPostMessages:NO
		canEditMessages:NO canDeleteMessages:YES canInviteUsers:YES canRestrictMembers:YES canPinMessages:YES
		canManageTopics:NO canPromoteMembers:NO canManageVideoChats:YES canPostStories:NO canEditStories:NO
		canDeleteStories:NO canManageDirectMessages:NO canManageTags:NO canSendWelcomeMessages:NO isAnonymous:NO];
}

- (NSArray<NSNumber *> *)permissionFlags {
	NSMutableArray *flags = [NSMutableArray array];
	for (NSInteger flag = 0; flag < TDChatPermissionsFlagCount; flag++)
		[flags addObject:@(flag)];
	return flags;
}

- (NSArray<NSNumber *> *)administratorFlags {
	NSMutableArray *flags = [NSMutableArray array];
	for (NSInteger flag = 0; flag < TDChatAdministratorRightsFlagCount; flag++)
		if (flag != TDChatAdministratorRightsFlagCanSendWelcomeMessages)
			[flags addObject:@(flag)];
	return flags;
}

- (void)loadCurrentState {
	__weak typeof(self) weakSelf = self;
	if (_banning) {
		self.flags = @[];
		self.untilDate = 0;
		self.editable = YES;
		[self finishLoading];
		return;
	}
	if (_defaults) {
		self.flags = [self permissionFlags];
		[TGGroupService defaultPermissionsInGroup:_chatId completion:^(TDChatPermissions *defaultPermissions, TDError *error) {
			TGMemberRightsViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error || !defaultPermissions) {
				[strongSelf showLoadFailure];
				return;
			}
			strongSelf.permissions = defaultPermissions;
			strongSelf.editable = YES;
			[strongSelf finishLoading];
		}];
		return;
	}
	if (_restricting) {
		self.flags = [self permissionFlags];
		void (^apply)(TDChatPermissions *, BOOL, NSInteger, TDError *) = ^(TDChatPermissions *permissionsObject, BOOL isRestricted, NSInteger untilDate, TDError *error) {
			TGMemberRightsViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error || !permissionsObject) {
				[strongSelf showLoadFailure];
				return;
			}
			strongSelf.untilDate = untilDate;
			strongSelf.permissions = permissionsObject;
			strongSelf.editable = YES;
			[strongSelf finishLoading];
		};
		[TGGroupService permissionsOfUser:_userId inGroup:_chatId completion:apply];
		return;
	}

	self.flags = self.basicGroupAdmin ? @[] : [self administratorFlags];
	void (^apply)(TDChatMember *, TDError *) =
		^(TDChatMember *member, TDError *error) {
			TGMemberRightsViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showLoadFailure];
				return;
			}
			TGGroupMemberStatus status = TGGroupsMemberStatusOf(member.status);
			BOOL canBeEdited = TGGroupsCanBeEdited(member.status);
			NSString *customTitle = member.tag;
			BOOL alreadyAdmin = status == TGGroupMemberStatusAdministrator || status == TGGroupMemberStatusCreator;
			strongSelf.adminRights = alreadyAdmin ? TGGroupsAdministratorRightsOf(member.status) : [strongSelf defaultAdminRights];
			strongSelf.rankTitle = customTitle.length ? customTitle : nil;
			strongSelf.editable = canBeEdited || !alreadyAdmin;
			[strongSelf finishLoading];
		};
	[TGGroupService memberOfUser:_userId inGroup:_chatId completion:apply];
}

- (void)showLoadFailure {
	self.loadFailed = YES;
	[self refreshModels];
}

- (void)finishLoading {
	self.loaded = YES;
	[self refreshModels];
}

- (BOOL)hasTitleSection {
	return !_restricting && !_defaults && !_banning;
}

- (BOOL)showsRankSection {
	return [self hasTitleSection] && self.loaded;
}

- (BOOL)showsDurationSection {
	return !_defaults && (_restricting || _banning) && self.loaded && self.editable;
}

- (BOOL)showsTransferSection {
	return !_defaults && !_restricting && !_banning && self.canTransferOwnership && self.loaded && self.editable;
}

- (BOOL)showsDone {
	return self.loaded && self.editable;
}

- (BOOL)isSaveEnabled {
	return !self.saving;
}

- (BOOL)isEditable {
	return self.editable;
}

- (BOOL)isReadOnly {
	return !self.editable;
}

- (BOOL)isLoading {
	return !self.loaded && !self.loadFailed;
}

- (BOOL)showsFailure {
	return self.loadFailed;
}

- (NSString *)screenTitle {
	if (_defaults)
		return TGStr_GroupInfo_Permissions();
	if (_banning)
		return TGStr_Channel_BanUser_Title();
	return _restricting ? TGStr_Channel_BanUser_PermissionsHeader() : TGStr_Bot_AddToChat_Add_AdminRights();
}

- (NSString *)rankFooter {
	return TGStr_Group_EditAdmin_RankInfo(TGStr_Group_EditAdmin_RankAdminPlaceholder());
}

- (NSString *)customTitle {
	return self.rankTitle;
}

- (void)setCustomTitle:(NSString *)text {
	NSString *trimmed = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	_customTitleEdited = YES;
	self.rankTitle = trimmed.length ? trimmed : nil;
}

- (NSString *)rightsHeader {
	if (_banning)
		return nil;
	if (_defaults)
		return TGStr_GroupInfo_Permissions_SectionTitle();
	if (self.basicGroupAdmin)
		return nil;
	return _restricting ? TGStr_GroupPermission_SectionTitle() : TGStr_Channel_EditAdmin_PermissionsHeader();
}

- (NSString *)rightsFooter {
	if (_banning)
		return TGStr_MemberRights_BannedFooter(self.memberName);
	if (_defaults)
		return TGStr_MemberRights_DefaultsFooter();
	if (self.basicGroupAdmin)
		return TGStr_MemberRights_BasicGroupAdminFooter();
	if (!self.editable)
		return _restricting ? TGStr_GroupPermission_EditingDisabled() : TGStr_Channel_EditAdmin_CannotEdit();
	if (_restricting)
		return TGStr_MemberRights_RestrictingFooter(self.memberName);
	return TGStr_MemberRights_AdminRightsFooter(self.memberName);
}

- (BOOL)flagIsOn:(NSInteger)flag {
	if (_defaults || _restricting)
		return [self.permissions valueOfFlag:(TDChatPermissionsFlag)flag];
	return [self.adminRights valueOfFlag:(TDChatAdministratorRightsFlag)flag];
}

- (NSArray *)rightRows {
	if (!self.loaded)
		return @[];
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.flags.count];
	for (NSNumber *flagNumber in self.flags) {
		NSInteger flag = flagNumber.integerValue;
		BOOL on = [self flagIsOn:flag];
		NSString *key = _restricting || _defaults ? [TDChatPermissions nameOfFlag:(TDChatPermissionsFlag)flag]
												  : [TDChatAdministratorRights nameOfFlag:(TDChatAdministratorRightsFlag)flag];
		NSString *title = _restricting || _defaults ? TGTitleForMemberPermissionKey(key) : TGTitleForAdministratorRightKey(key);
		NSMutableDictionary *row = [NSMutableDictionary dictionary];
		row[@"flag"] = flagNumber;
		row[@"key"] = key;
		if (title.length)
			row[@"title"] = title;
		row[@"on"] = [NSNumber numberWithBool:on];
		[rows addObject:row];
	}
	return rows;
}

- (NSString *)durationText {
	return TGMembersDurationText(self.untilDate);
}

- (NSString *)durationFooter {
	if (self.untilDate > 0)
		return TGStr_MemberRights_RestrictionsLiftAutomatically();
	return TGStr_MemberRights_RestrictionsStayUntilLifted();
}

- (void)chooseDuration {
	NSUInteger section = [self.screen.sections indexOfObjectPassingTest:^BOOL(TGTableSection *candidate, NSUInteger index, BOOL *stop) {
		return [candidate.identifier isEqualToString:@"duration"];
	}];
	if (section == NSNotFound)
		return;
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Channel_BanUser_BlockFor()
					  delegate:self
				   otherTitles:@[ TGStr_MessageTimer_Days(1), TGStr_MessageTimer_Weeks(1),
						   TGStr_MessageTimer_Months(1), TGStr_MessageTimer_Forever() ]
				  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
			destructiveButtonIndex:NULL
				 cancelButtonIndex:&cancelIndex];
	NSIndexPath *indexPath = [NSIndexPath indexPathForRow:0 inSection:(NSInteger)section];
	[sheet tg_showFromRect:[self.tableView rectForRowAtIndexPath:indexPath] inView:self.tableView];
}

- (NSString *)transferFooter {
	return TGStr_MemberRights_OwnerTransferFooter(self.memberName);
}

- (void)transferOwnership {
	if (self.onTransferOwnership)
		self.onTransferOwnership();
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == actionSheet.cancelButtonIndex)
		return;
	NSInteger now = (NSInteger)[[NSDate date] timeIntervalSince1970];
	switch (buttonIndex) {
		case 0:
			self.untilDate = now + kMemberDurationDay;
			break;
		case 1:
			self.untilDate = now + kMemberDurationWeek;
			break;
		case 2:
			self.untilDate = now + kMemberDurationMonth;
			break;
		case 3:
			self.untilDate = 0;
			break;
	}
	[self refreshScreen];
}

- (void)save {
	if (self.saving || !self.editable)
		return;
	self.saving = YES;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	void (^done)(TDError *) = ^(TDError *error) {
		TGMemberRightsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.saving = NO;
		if (error) {
			[strongSelf refreshScreen];
			[[[TGAlertView alloc] initWithTitle:nil
										message:TGStr_GroupMembers_CouldNotSaveChanges()
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		if (strongSelf.onSaved)
			strongSelf.onSaved();
		[strongSelf.navigationController popViewControllerAnimated:YES];
	};

	if (_defaults) {
		[TGGroupService setChatPermissionsWithChatId:_chatId
										 permissions:self.permissions
										  completion:^(TDOk *result, TDError *error) {
			done(error);
		}];
		return;
	}
	if (_banning) {
		[TGGroupService banMemberWithChatId:_chatId
								   memberId:[[TDMessageSenderUser alloc] initWithUserId:_userId]
							bannedUntilDate:(int32_t)self.untilDate
								 completion:^(TDOk *result, TDError *error) {
			done(error);
		}];
		return;
	}
	if (_restricting) {
		[TGGroupService setMemberStatusWithChatId:_chatId
										 memberId:[[TDMessageSenderUser alloc] initWithUserId:_userId]
										   status:[[TDChatMemberStatusRestricted alloc] initWithIsMember:YES restrictedUntilDate:(int32_t)self.untilDate permissions:self.permissions]
										   completion:^(TDOk *result, TDError *error) {
			done(error);
		}];
		return;
	}
	[TGGroupService promoteMember:_userId
							 inGroup:_chatId
							  rights:self.adminRights
						 customTitle:_customTitleEdited ? (self.rankTitle ?: @"") : nil
						  completion:^(TDError *statusError, TDError *tagError) {
							  TGMemberRightsViewController *strongSelf = weakSelf;
							  if (!strongSelf)
								  return;
							  strongSelf.saving = NO;
							  if (statusError) {
								  [strongSelf refreshScreen];
								  [[[TGAlertView alloc] initWithTitle:nil
															  message:TGStr_GroupMembers_CouldNotSaveChanges()
															 delegate:nil
														cancelButtonTitle:TGStr_Common_OK()
														otherButtonTitles:nil] show];
								  return;
							  }
							  if (tagError) {
								  [[[TGAlertView alloc] initWithTitle:nil
															  message:TGStr_GroupMembers_CouldNotSaveCustomTitle()
															 delegate:nil
														cancelButtonTitle:TGStr_Common_OK()
														otherButtonTitles:nil] show];
							  }
							  if (strongSelf.onSaved)
								  strongSelf.onSaved();
							  [strongSelf.navigationController popViewControllerAnimated:YES];
						  }];
}

- (void)refreshModels {
	if (!self.isViewLoaded)
		return;
	self.list.models = [self rightRows];
	[self refreshScreen];
}

#pragma mark list handler

- (void)loadModelsWithCompletion:(void (^)(TGMemberRightsModels *container, NSError *error))completion {
	TGMemberRightsModels *container = [[TGMemberRightsModels alloc] init];
	container.models = [self rightRows];
	completion(container, nil);
}

- (void)setModel:(NSDictionary *)model on:(BOOL)on {
	NSNumber *flag = model[@"flag"];
	if (![flag isKindOfClass:[NSNumber class]])
		return;
	if (_defaults || _restricting)
		self.permissions = [self.permissions objectBySettingFlag:(TDChatPermissionsFlag)flag.integerValue to:on];
	else
		self.adminRights = [self.adminRights objectBySettingFlag:(TDChatAdministratorRightsFlag)flag.integerValue to:on];
}

@end
