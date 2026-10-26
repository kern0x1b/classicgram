#import "TGGroupedCaption.h"
#import "TGListBackground.h"
#import "TGClient+ChatState.h"
#import "TGSettingValueText.h"
#import "TGActionSheet.h"
#import "TGPrivacyViewController.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Privacy.h"
#import "TGClient+Account.h"
#import "TGClient+Network.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGSessionsViewController.h"
#import "TGPasscodeLock.h"
#import "TGSecurityStepViewController.h"
#import "TGHiddenStoriesViewController.h"
#import "TGCloseFriendsViewController.h"
#import "TGConnectedWebsitesViewController.h"
#import "TGActionSheetIndexBuilder.h"

void TGPrivacyComplain(NSString *message) {
	UIAlertView *alert = [[UIAlertView alloc]
			initWithTitle:nil
				  message:message
				 delegate:nil
		cancelButtonTitle:TGStr_Common_OK()
		otherButtonTitles:nil];
	[alert show];
}

#pragma mark - the hub

@interface TGPrivacyViewController () <UIActionSheetDelegate, UIAlertViewDelegate>
@property (nonatomic, strong) NSMutableDictionary *ruleValues;
@property (nonatomic, assign) BOOL passwordOn;
@property (nonatomic, assign) BOOL passwordLoaded;
@property (nonatomic, assign) NSInteger autoDeleteSeconds;
@property (nonatomic, assign) BOOL autoDeleteLoaded;
@property (nonatomic, assign) BOOL autoDeleteFailed;
@property (nonatomic, assign) BOOL newChatsFromEverybody;
@property (nonatomic, assign) BOOL newChatsLoaded;
@property (nonatomic, assign) BOOL readDateShown;
@property (nonatomic, assign) BOOL readDateLoaded;
@property (nonatomic, assign) NSInteger accountTtlDays;
@property (nonatomic, assign) BOOL accountTtlLoaded;
@property (nonatomic, strong) NSString *loginEmailPattern;
@end

@implementation TGPrivacyViewController

- (instancetype)init {
	self = [super initWithStyle:UITableViewStyleGrouped];
	if (self)
		_ruleValues = [NSMutableDictionary dictionary];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = TGStr_Settings_PrivacySettings();
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;
	self.tableView.backgroundColor = TGGroupedListBackground();
	self.tableView.rowHeight = 44;
	TGApplyRTLTableMirroring(self.tableView);
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	[self.tableView reloadData];
	[self reload];
}

- (void)tableView:(UITableView *)tableView
	  willDisplayCell:(UITableViewCell *)cell
	forRowAtIndexPath:(NSIndexPath *)indexPath {
	TGApplyRTLCellMirroring(cell);
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	for (NSString *setting in [TGClient privacySettingNames]) {
		[[TGClient shared] privacyRuleDetailed:setting completion:^(NSDictionary *info) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf || ![info isKindOfClass:[NSDictionary class]])
				return;
			id value = info[@"value"];
			if ([value isKindOfClass:[NSString class]])
				strongSelf.ruleValues[setting] = value;
			[strongSelf.tableView reloadData];
		}];
	}

	[[TGClient shared] passwordStateWithCompletion:^(NSDictionary *state) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSDictionary *info = [state isKindOfClass:[NSDictionary class]] ? state : nil;
		strongSelf.passwordLoaded = (info != nil);
		strongSelf.passwordOn = [info[@"hasPassword"] boolValue];
		id pattern = info[@"loginEmailPattern"];
		strongSelf.loginEmailPattern =
			([pattern isKindOfClass:[NSString class]] && [pattern length]) ? pattern : nil;
		[strongSelf.tableView reloadData];
	}];

	[[TGClient shared] defaultAutoDeleteSecondsWithCompletion:^(NSInteger seconds, BOOL failed) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.autoDeleteLoaded = !failed;
		strongSelf.autoDeleteFailed = failed;
		strongSelf.autoDeleteSeconds = failed ? strongSelf.autoDeleteSeconds : seconds;
		[strongSelf.tableView reloadData];
	}];

	[[TGClient shared] newChatPrivacySettingsWithCompletion:^(NSDictionary *info) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || ![info isKindOfClass:[NSDictionary class]])
			return;
		strongSelf.newChatsLoaded = YES;
		strongSelf.newChatsFromEverybody = [info[@"allowUnknownUsers"] boolValue];
		[strongSelf.tableView reloadData];
	}];

	[[TGClient shared] accountTtlWithCompletion:^(BOOL ok, NSInteger days) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !ok)
			return;
		strongSelf.accountTtlLoaded = YES;
		strongSelf.accountTtlDays = days;
		[strongSelf.tableView reloadData];
	}];

	[[TGClient shared] readDatePrivacyShowWithCompletion:^(BOOL show, BOOL failed) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || failed)
			return;
		strongSelf.readDateLoaded = YES;
		strongSelf.readDateShown = show;
		[strongSelf.tableView reloadData];
	}];
}

- (NSArray *)autoDeleteOptions {
	return [NSArray arrayWithObjects:
			[NSNumber numberWithInteger:0],
		[NSNumber numberWithInteger:24 * 60 * 60],
		[NSNumber numberWithInteger:7 * 24 * 60 * 60],
		[NSNumber numberWithInteger:31 * 24 * 60 * 60], nil];
}

- (NSString *)autoDeleteTitleForSeconds:(NSInteger)seconds {
	if (seconds <= 0)
		return TGStr_Autoremove_OptionOff();
	if (seconds >= 31 * 24 * 60 * 60)
		return TGStr_Privacy_AutoDelete_OneMonth();
	if (seconds >= 7 * 24 * 60 * 60)
		return TGStr_Privacy_AutoDelete_OneWeek();
	if (seconds >= 24 * 60 * 60)
		return TGStr_Privacy_AutoDelete_OneDay();
	NSInteger hours = seconds / 3600;
	return TGStr_Privacy_AutoDelete_HoursCount(hours);
}

- (void)showAutoDeletePicker {
	NSMutableArray *titles = [NSMutableArray array];
	for (NSNumber *option in [self autoDeleteOptions]) {
		NSString *title = [self autoDeleteTitleForSeconds:[option integerValue]];
		if ([option integerValue] == self.autoDeleteSeconds)
			title = [title stringByAppendingString:@" ✓"];
		[titles addObject:title];
	}
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_PeerInfo_AutoremoveMessages()
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 91;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.navigationController.view.bounds), CGRectGetMidY(self.navigationController.view.bounds), 1, 1)
					 inView:self.navigationController.view];
}

- (void)showNewChatsPicker {
	BOOL everybody = self.newChatsLoaded && self.newChatsFromEverybody;
	BOOL contacts = self.newChatsLoaded && !self.newChatsFromEverybody;
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Privacy_Messages_SectionTitle()
					  delegate:self
				   otherTitles:@[ everybody ? [TGStr_PrivacySettings_LastSeenEverybody() stringByAppendingString:@" ✓"] : TGStr_PrivacySettings_LastSeenEverybody(),
					   contacts ? [TGStr_PrivacySettings_LastSeenContacts() stringByAppendingString:@" ✓"] : TGStr_PrivacySettings_LastSeenContacts() ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 92;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.navigationController.view.bounds), CGRectGetMidY(self.navigationController.view.bounds), 1, 1)
					 inView:self.navigationController.view];
}

- (void)readReceiptsToggled:(UISwitch *)toggle {
	[self applyReadDateShown:toggle.on];
}

- (void)sensitiveContentToggled:(UISwitch *)toggle {
	[TGClient shared].ignoresSensitiveContentRestrictions = toggle.on;
	[[TGClient shared] setOptionNamed:@"ignore_sensitive_content_restrictions"
								 value:@(toggle.on)
							 isBoolean:YES];
}

- (void)applyReadDateShown:(BOOL)shown {
	if (shown == self.readDateShown && self.readDateLoaded)
		return;
	BOOL previous = self.readDateShown;
	BOOL previouslyLoaded = self.readDateLoaded;
	self.readDateShown = shown;
	self.readDateLoaded = YES;
	[self.tableView reloadData];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setReadDatePrivacyShow:shown completion:^(BOOL ok) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (ok || !strongSelf)
			return;
		strongSelf.readDateShown = previous;
		strongSelf.readDateLoaded = previouslyLoaded;
		[strongSelf.tableView reloadData];
		TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
	}];
}

- (void)showAccountTtlPicker {
	NSMutableArray *titles = [NSMutableArray array];
	for (NSNumber *option in [self accountTtlOptions]) {
		NSString *title = [self accountTtlTitleForDays:[option integerValue]];
		if ([option integerValue] == self.accountTtlDays)
			title = [title stringByAppendingString:@" ✓"];
		[titles addObject:title];
	}
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_PrivacySettings_DeleteAccountIfAwayFor()
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 93;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.navigationController.view.bounds), CGRectGetMidY(self.navigationController.view.bounds), 1, 1)
					 inView:self.navigationController.view];
}

- (NSArray *)accountTtlOptions {
	return [NSArray arrayWithObjects:
			[NSNumber numberWithInteger:30],
		[NSNumber numberWithInteger:90],
		[NSNumber numberWithInteger:180],
		[NSNumber numberWithInteger:365], nil];
}

- (NSString *)accountTtlTitleForDays:(NSInteger)days {
	if (days >= 365)
		return TGStr_Privacy_AccountTtl_OneYear();
	if (days >= 180)
		return TGStr_Privacy_AccountTtl_SixMonths();
	if (days >= 90)
		return TGStr_Privacy_AccountTtl_ThreeMonths();
	return TGStr_Privacy_AutoDelete_OneMonth();
}

- (void)confirmAccountDeletion {
	UIAlertView *alert = [[UIAlertView alloc]
			initWithTitle:TGStr_DeleteAccount_ConfirmationAlertDelete()
				  message:TGStr_DeleteAccount_ConfirmationAlertText()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_Delete(), nil];
	alert.tag = 500;
	[alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag != 500)
		return;
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	[self beginAccountDeletion];
}

- (void)beginAccountDeletion {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] passwordStateWithCompletion:^(NSDictionary *state) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![state isKindOfClass:[NSDictionary class]]) {
			TGPrivacyComplain(TGStr_DeleteAccount_CouldNotBeDeletedMessage());
			return;
		}
		if ([state[@"hasPassword"] boolValue]) {
			[strongSelf askAccountDeletionPassword];
			return;
		}
		[strongSelf deleteAccountWithPassword:@"" step:nil];
	}];
}

- (void)askAccountDeletionPassword {
	__weak typeof(self) weakSelf = self;
	TGSecurityStepViewController *step = [[TGSecurityStepViewController alloc] init];
	step.stepTitle = TGStr_LoginPassword_PasswordPlaceholder();
	step.stepCaption = TGStr_TwoStepAuth_EnterPasswordPassword();
	step.placeholder = TGStr_LoginPassword_PasswordPlaceholder();
	step.footerText = TGStr_DeleteAccount_EnterPasswordFooter();
	step.actionTitle = TGStr_DeleteAccount_ConfirmationAlertDelete();
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!text.length) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_PleaseEnterYourPassword()];
			return;
		}
		[sender setBusy:YES];
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf deleteAccountWithPassword:text step:sender];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)deleteAccountWithPassword:(NSString *)password step:(TGSecurityStepViewController *)step {
	[[TGClient shared] deleteAccountWithReason:@"Deleted from Settings"
									   password:password
									 completion:^(BOOL ok) {
		if (ok)
			return;
		if (step)
			[step refuseWithMessage:TGStr_TwoStepAuth_ThatPasswordIsWrong()];
		else
			TGPrivacyComplain(TGStr_DeleteAccount_CouldNotBeDeletedMessage());
	}];
}

- (void)applyNewChatsFromEverybody:(BOOL)fromEverybody {
	if (fromEverybody == self.newChatsFromEverybody && self.newChatsLoaded)
		return;
	BOOL previous = self.newChatsFromEverybody;
	BOOL previouslyLoaded = self.newChatsLoaded;
	self.newChatsFromEverybody = fromEverybody;
	self.newChatsLoaded = YES;
	[self.tableView reloadData];

	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client setNewChatPrivacyAllowsUnknownUsers:fromEverybody completion:^(BOOL ok) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (ok || !strongSelf)
			return;
		strongSelf.newChatsFromEverybody = previous;
		strongSelf.newChatsLoaded = previouslyLoaded;
		[strongSelf.tableView reloadData];
		TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
	}];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex)
		return;
	if (sheet.tag == 92) {
		[self applyNewChatsFromEverybody:index == 0];
		return;
	}
	if (sheet.tag == 93) {
		NSArray *options = [self accountTtlOptions];
		if (index < 0 || index >= (NSInteger)options.count)
			return;
		NSInteger previousDays = self.accountTtlDays;
		BOOL previouslyLoaded = self.accountTtlLoaded;
		self.accountTtlDays = [[options objectAtIndex:index] integerValue];
		self.accountTtlLoaded = YES;
		[self.tableView reloadData];

		__weak typeof(self) weakSelf = self;
		[[TGClient shared] setAccountTtlDays:self.accountTtlDays completion:^(BOOL ok) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (ok || !strongSelf)
				return;
			strongSelf.accountTtlDays = previousDays;
			strongSelf.accountTtlLoaded = previouslyLoaded;
			[strongSelf.tableView reloadData];
			TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
		}];
		return;
	}
	if (sheet.tag != 91)
		return;
	NSArray *options = [self autoDeleteOptions];
	if (index < 0 || index >= (NSInteger)options.count)
		return;
	NSInteger previous = self.autoDeleteSeconds;
	NSInteger picked = [[options objectAtIndex:index] integerValue];
	self.autoDeleteSeconds = picked;
	[self.tableView reloadData];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setDefaultAutoDeleteSeconds:picked completion:^(BOOL ok) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (ok || !strongSelf)
			return;
		strongSelf.autoDeleteSeconds = previous;
		[strongSelf.tableView reloadData];
		TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
	}];
}

- (NSArray *)settings {
	return [TGClient privacySettingNames] ?: [NSArray array];
}

- (NSString *)shortTitleForValue:(NSString *)value {
	if (!value.length)
		return @"...";
	if ([value isEqualToString:@"contacts"])
		return TGStr_PrivacySettings_LastSeenContacts();
	if ([value isEqualToString:@"nobody"])
		return TGStr_PrivacySettings_LastSeenNobody();
	return TGStr_PrivacySettings_LastSeenEverybody();
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return 4;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if (section == 0)
		return 5;
	if (section == 1)
		return 1;
	if (section == 2)
		return (NSInteger)[self settings].count + 5;
	return 2;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	if (section == 2)
		return TGStr_PrivacySettings_PrivacyTitle();
	return nil;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	return [[TGTheme shared] groupedHeaderHeightForTitle:
			[self tableView:tableView titleForHeaderInSection:section]];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	TGTheme *theme = [TGTheme shared];
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	UIView *header = [theme groupedHeaderViewWithTitle:title width:tableView.bounds.size.width];
	TGApplyRTLHeaderMirroring(header);
	return header;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
	if (section == 0)
		return TGStr_Privacy_SecuritySectionFooter();
	if (section == 1)
		return TGStr_PrivacySettings_LoginEmailSetupInfo();
	if (section == 2)
		return TGStr_Privacy_WhoMaySeeAndReachYou();
	return TGStr_PrivacySettings_DeleteAccountHelp();
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
	return TGGroupedTableFooterHeight(tableView, [self tableView:tableView titleForFooterInSection:section]);
}

- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
	TGTheme *theme = [TGTheme shared];
	NSString *caption = [self tableView:tableView titleForFooterInSection:section];
	UIView *footer = [theme groupedCommentViewWithText:caption width:tableView.bounds.size.width];
	TGApplyRTLHeaderMirroring(footer);
	return footer;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"row"];
	if (!cell)
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1
									  reuseIdentifier:@"row"];
	[[TGTheme shared] styleCell:cell];
	cell.textLabel.font = [UIFont boldSystemFontOfSize:17];
	cell.textLabel.textAlignment = TGLocalizedLeadingTextAlignment();
	cell.textLabel.textColor = [[TGTheme shared] groupedTitleColour];
	cell.detailTextLabel.font = [UIFont systemFontOfSize:16];
	cell.detailTextLabel.textColor = [[TGTheme shared] cellDetailColour];
	cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
	cell.accessoryView = nil;
	cell.selectionStyle = UITableViewCellSelectionStyleBlue;

	if (indexPath.section == 0) {
		[self configureSecurityCell:cell atRow:indexPath.row];
		return cell;
	}
	if (indexPath.section == 1) {
		cell.textLabel.text = TGStr_PrivacySettings_LoginEmail();
		cell.detailTextLabel.text = !self.passwordLoaded
			? @"..."
			: (self.loginEmailPattern ?: TGStr_PrivacySettings_PasscodeOff());
		return cell;
	}
	if (indexPath.section == 2) {
		[self configurePrivacyCell:cell atRow:indexPath.row];
		return cell;
	}
	[self configureDeleteAccountCell:cell atRow:indexPath.row];
	return cell;
}

- (void)configureDeleteAccountCell:(UITableViewCell *)cell atRow:(NSInteger)row {
	if (row == 1) {
		[TGIcons actionButtonInCell:cell
							  title:TGStr_DeleteAccount_DeleteNowTitle()
							   kind:TGActionButtonKindDestructive
							 target:self
							 action:@selector(confirmAccountDeletion)];
		return;
	}
	[TGIcons removeActionButtonFromCell:cell];
	cell.textLabel.text = TGStr_PrivacySettings_DeleteAccountIfAwayFor();
	cell.detailTextLabel.text = self.accountTtlLoaded
		? [self accountTtlTitleForDays:self.accountTtlDays]
		: @"...";
}

- (void)configurePrivacyCell:(UITableViewCell *)cell atRow:(NSInteger)row {
	NSArray *settings = [self settings];
	if ((NSUInteger)row < settings.count) {
		NSString *setting = settings[row];
		cell.textLabel.text = [TGClient titleForPrivacySetting:setting];
		cell.detailTextLabel.text = [self shortTitleForValue:self.ruleValues[setting]];
		return;
	}
	NSInteger extra = row - (NSInteger)settings.count;
	if (extra == 0) {
		cell.textLabel.text = TGStr_Privacy_Messages_SectionTitle();
		cell.detailTextLabel.text = self.newChatsLoaded
			? (self.newChatsFromEverybody ? TGStr_PrivacySettings_LastSeenEverybody()
										  : TGStr_PrivacySettings_LastSeenContacts())
			: @"...";
		return;
	}
	if (extra == 1) {
		cell.textLabel.text = TGStr_Settings_Privacy_ReadTime();
		cell.detailTextLabel.text = @"";
		cell.accessoryType = UITableViewCellAccessoryNone;
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
		UISwitch *toggle = [[UISwitch alloc] init];
		toggle.on = self.readDateLoaded && self.readDateShown;
		toggle.enabled = self.readDateLoaded;
		[toggle addTarget:self action:@selector(readReceiptsToggled:) forControlEvents:UIControlEventValueChanged];
		cell.accessoryView = toggle;
		return;
	}
	if (extra == 2) {
		cell.textLabel.text = TGStr_Story_Privacy_CategoryCloseFriends();
		cell.detailTextLabel.text = @"";
		return;
	}
	if (extra == 3) {
		cell.textLabel.text = TGStr_Story_Privacy_HideMyStoriesFrom();
		cell.detailTextLabel.text = @"";
		return;
	}
	cell.textLabel.text = TGStr_SensitiveContent_ShowInChats();
	cell.detailTextLabel.text = @"";
	cell.accessoryType = UITableViewCellAccessoryNone;
	cell.selectionStyle = UITableViewCellSelectionStyleNone;
	UISwitch *sensitiveToggle = [[UISwitch alloc] init];
	sensitiveToggle.on = [TGClient shared].ignoresSensitiveContentRestrictions;
	sensitiveToggle.enabled = [TGClient shared].canIgnoreSensitiveContentRestrictions;
	[sensitiveToggle addTarget:self action:@selector(sensitiveContentToggled:) forControlEvents:UIControlEventValueChanged];
	cell.accessoryView = sensitiveToggle;
}

- (void)configureSecurityCell:(UITableViewCell *)cell atRow:(NSInteger)row {
	if (row == 0) {
		cell.textLabel.text = TGStr_Settings_BlockedUsers();
		cell.detailTextLabel.text = @"";
		return;
	}
	if (row == 1) {
		cell.textLabel.text = TGStr_AuthSessions_LoggedInWithTelegram();
		cell.detailTextLabel.text = @"";
		return;
	}
	if (row == 2) {
		cell.textLabel.text = TGStr_PrivacySettings_Passcode();
		cell.detailTextLabel.text = [[TGPasscodeLock shared] isSet]
			? TGStr_PrivacySettings_PasscodeOn()
			: TGStr_PrivacySettings_PasscodeOff();
		return;
	}
	if (row == 3) {
		cell.textLabel.text = TGStr_PrivacySettings_TwoStepAuth();
		cell.detailTextLabel.text = self.passwordLoaded
			? (self.passwordOn ? TGStr_PrivacySettings_PasscodeOn() : TGStr_PrivacySettings_PasscodeOff())
			: @"...";
		return;
	}
	cell.textLabel.text = TGStr_PeerInfo_AutoremoveMessages();
	cell.detailTextLabel.text = TGSettingValueText(self.autoDeleteLoaded, self.autoDeleteFailed,
			[self autoDeleteTitleForSeconds:self.autoDeleteSeconds]);
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == 3 && indexPath.row == 1)
		return TGActionRowHeight();
	return 44;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	if (indexPath.section == 2) {
		NSArray *settings = [self settings];
		if ((NSUInteger)indexPath.row < settings.count) {
			TGPrivacyRuleViewController *rule = [[TGPrivacyRuleViewController alloc]
				initWithSetting:settings[indexPath.row]];
			[self.navigationController pushViewController:rule animated:YES];
			return;
		}
		NSInteger extra = indexPath.row - (NSInteger)settings.count;
		if (extra == 0) {
			[self showNewChatsPicker];
			return;
		}
		if (extra == 1)
			return;
		if (extra == 2) {
			[self.navigationController pushViewController:
					[[TGCloseFriendsViewController alloc] init]
												 animated:YES];
			return;
		}
		if (extra == 3) {
			[self.navigationController pushViewController:
					[[TGHiddenStoriesViewController alloc] init]
												 animated:YES];
			return;
		}
		return;
	}

	if (indexPath.section == 3) {
		if (indexPath.row != 1)
			[self showAccountTtlPicker];
		return;
	}

	if (indexPath.section == 1) {
		[self startLoginEmail];
		return;
	}

	if (indexPath.row == 0) {
		[self.navigationController pushViewController:
				[[TGBlockedUsersViewController alloc] init]
											 animated:YES];
		return;
	}
	if (indexPath.row == 1) {
		[self.navigationController pushViewController:
				[[TGConnectedWebsitesViewController alloc] init]
											 animated:YES];
		return;
	}
	if (indexPath.row == 2) {
		[self.navigationController pushViewController:
				[[TGPasscodeViewController alloc] init]
											 animated:YES];
		return;
	}
	if (indexPath.row == 3) {
		[self.navigationController pushViewController:
				[[TGTwoStepViewController alloc] init]
											 animated:YES];
		return;
	}
	[self showAutoDeletePicker];
}

- (void)startLoginEmail {
	__weak typeof(self) weakSelf = self;
	TGSecurityStepViewController *step = [[TGSecurityStepViewController alloc] init];
	step.stepTitle = TGStr_PrivacySettings_LoginEmail();
	step.stepCaption = TGStr_PrivacySettings_LoginEmailCaption();
	step.placeholder = TGStr_TwoStepAuth_Email();
	step.secure = NO;
	step.email = YES;
	step.footerText = self.loginEmailPattern
		? TGStr_PrivacySettings_LoginEmailFooterPattern(self.loginEmailPattern)
		: TGStr_PrivacySettings_LoginEmailFooterEmpty();
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if ([text rangeOfString:@"@"].location == NSNotFound || text.length < 5) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_EmailInvalid()];
			return;
		}
		[sender setBusy:YES];
		[[TGClient shared] setLoginEmailAddress:text
									 completion:^(NSString *pattern, NSInteger codeLength) {
										 __strong typeof(weakSelf) strongSelf = weakSelf;
										 if (!strongSelf)
											 return;
										 if (![pattern isKindOfClass:[NSString class]] || !pattern.length) {
											 [sender refuseWithMessage:TGStr_Login_EmailNotAllowedError()];
											 return;
										 }
										 [sender setBusy:NO];
										 [strongSelf askLoginEmailCodeSentTo:pattern length:codeLength];
									 }];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)askLoginEmailCodeSentTo:(NSString *)pattern length:(NSInteger)codeLength {
	__weak typeof(self) weakSelf = self;
	TGSecurityStepViewController *step = [[TGSecurityStepViewController alloc] init];
	step.stepTitle = TGStr_Login_Code();
	step.stepCaption = TGStr_Login_EnterCodeEmailTitle();
	step.placeholder = TGStr_Login_Code();
	step.secure = NO;
	step.numeric = YES;
	step.actionTitle = TGStr_Common_Done();
	step.skipTitle = TGStr_TwoStepAuth_SetupResendEmailCode();
	step.footerText = TGStr_Login_EnterCodeEmailText(pattern);
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!text.length) {
			[sender refuseWithMessage:TGStr_PrivacySettings_PleaseEnterTheCode()];
			return;
		}
		[sender setBusy:YES];
		[[TGClient shared] checkLoginEmailAddressCode:text completion:^(BOOL ok) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (!ok) {
				[sender refuseWithMessage:TGStr_Login_WrongCodeError()];
				return;
			}
			[strongSelf.navigationController popToViewController:strongSelf animated:YES];
			[strongSelf reload];
		}];
	};
	step.onSkip = ^{
		[[TGClient shared] resendLoginEmailAddressCodeWithCompletion:
				^(NSString *newPattern, NSInteger newLength) {
					TGPrivacyComplain([newPattern isKindOfClass:[NSString class]] && [newPattern length]
							? TGStr_TwoStepAuth_SetupResendEmailCodeAlert()
							: TGStr_PrivacySettings_CodeCouldNotBeSentAgain());
				}];
	};
	[self.navigationController pushViewController:step animated:YES];
}

@end
