#import "TGPasswordCheckOutcome.h"
#import "TGActionSheet.h"
#import "TGPrivacySettings.h"
#import "TGAlertView.h"
#import "TGPrivacyViewController.h"
#import "TGNetworkDerivation.h"
#import "TGPrivacyListBridge.h"
#import "TGPrivacyModels.h"
#import "TGPrivacyRowModel.h"
#import "TGClient+ChatState.h"
#import "TGClient+Privacy.h"
#import "TGClient+Account.h"
#import "TGClient+Network.h"
#import "TGPrivacyRule.h"
#import "TGAccountInfoService.h"
#import "TGPasswordService.h"
#import "TGPrivacyService.h"
#import "TGSettingsService.h"
#import "TGStarsService.h"
#import "TGCloseFriendsController.h"
#import "TGCloseFriendsScreenBridge.h"
#import "TGComplaintAlert.h"
#import "TGFriendlyError.h"
#import "TGConnectedWebsitesViewController.h"
#import "TGHiddenStoriesViewController.h"
#import "TGPasscodeLock.h"
#import "TGSecurityStepViewController.h"
#import "TGStrings.h"
#import "TGTableOption.h"
#import "TGTableRow.h"
#import "TDLib.h"

@interface TGPrivacyViewController () <TGPrivacyListHandler>
@property (nonatomic, strong) TGPrivacyListBridge *list;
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
@property (nonatomic, assign) BOOL sensitiveOn;
@property (nonatomic, assign) NSInteger accountTtlDays;
@property (nonatomic, assign) BOOL accountTtlLoaded;
@property (nonatomic, strong) NSString *loginEmailPattern;
@end

@implementation TGPrivacyViewController

- (instancetype)init {
	TGPrivacyListBridge *list = [[TGPrivacyListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_ruleValues = [NSMutableDictionary dictionary];
		_sensitiveOn = [TGPrivacyService ignoresSensitiveContentRestrictions];
	}
	return self;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self reload];
}

- (void)loadModelsWithCompletion:(void (^)(TGPrivacyModels *container, NSError *error))completion {
	[self reload];
	TGPrivacyModels *container = [[TGPrivacyModels alloc] init];
	container.models = [self buildRowModels];
	completion(container, nil);
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	self.sensitiveOn = [TGPrivacyService ignoresSensitiveContentRestrictions];
	for (NSString *setting in [TGPrivacySettings privacySettingNames]) {
		[TGPrivacyService privacyRuleDetailed:setting completion:^(TGPrivacyRule *rule, TDError *error) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf || error)
				return;
			if (rule.value != TGPrivacyBaseValueUnknown)
				strongSelf.ruleValues[setting] = @(rule.value);
			else
				[strongSelf.ruleValues removeObjectForKey:setting];
			[strongSelf updateRows];
		}];
	}

	[TGPasswordService passwordStateWithCompletion:^(TDPasswordState *state) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		TDPasswordState *info = state;
		strongSelf.passwordLoaded = (info != nil);
		strongSelf.passwordOn = info.hasPassword;
		NSString *pattern = info.loginEmailAddressPattern;
		strongSelf.loginEmailPattern =
			pattern.length ? pattern : nil;
		[strongSelf updateRows];
	}];

	[TGPrivacyService defaultAutoDeleteSecondsWithCompletion:^(NSInteger seconds, BOOL failed) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.autoDeleteLoaded = !failed;
		strongSelf.autoDeleteFailed = failed;
		strongSelf.autoDeleteSeconds = failed ? strongSelf.autoDeleteSeconds : seconds;
		[strongSelf updateRows];
	}];

	[TGStarsService newChatPrivacySettingsWithCompletion:^(TDNewChatPrivacySettings *settings, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		strongSelf.newChatsLoaded = YES;
		strongSelf.newChatsFromEverybody = settings.allowNewChatsFromUnknownUsers;
		[strongSelf updateRows];
	}];

	[TGSettingsService accountTtlWithCompletion:^(BOOL ok, NSInteger days) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !ok)
			return;
		strongSelf.accountTtlLoaded = YES;
		strongSelf.accountTtlDays = days;
		[strongSelf updateRows];
	}];

	[TGPrivacyService readDatePrivacySettingsWithCompletion:^(TDReadDatePrivacySettings *settings, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		strongSelf.readDateLoaded = YES;
		strongSelf.readDateShown = settings.showReadDate;
		[strongSelf updateRows];
	}];
}

- (NSArray *)settings {
	return [TGPrivacySettings privacySettingNames] ?: [NSArray array];
}

- (NSString *)shortTitleForValue:(NSNumber *)value {
	if (!value)
		return @"...";
	switch ((TGPrivacyBaseValue)value.integerValue) {
		case TGPrivacyBaseValueContacts:
			return TGStr_PrivacySettings_LastSeenContacts();
		case TGPrivacyBaseValueNobody:
			return TGStr_PrivacySettings_LastSeenNobody();
		case TGPrivacyBaseValueEverybody:
		case TGPrivacyBaseValueUnknown:
			return TGStr_PrivacySettings_LastSeenEverybody();
	}
}

- (NSArray *)buildRowModels {
	NSMutableArray *models = [NSMutableArray array];
	for (NSString *setting in self.settings) {
		[models addObject:[TGPrivacyRowModel ruleWithSetting:setting
													   title:[TGPrivacySettings titleForPrivacySetting:setting]
													  detail:[self shortTitleForValue:self.ruleValues[setting]]]];
	}
	NSInteger newChatsCurrent = (self.newChatsLoaded && self.newChatsFromEverybody) ? 1 : 0;
	[models addObject:[TGPrivacyRowModel newChatsWithCurrent:newChatsCurrent
													 detail:self.newChatsLoaded ? nil : @"..."
													enabled:self.newChatsLoaded]];
	[models addObject:[TGPrivacyRowModel readDateWithOn:(self.readDateLoaded && self.readDateShown)
											   enabled:self.readDateLoaded]];
	[models addObject:[TGPrivacyRowModel closeFriends]];
	[models addObject:[TGPrivacyRowModel hiddenStories]];
	[models addObject:[TGPrivacyRowModel sensitiveWithOn:self.sensitiveOn
											   enabled:[TGPrivacyService canIgnoreSensitiveContentRestrictions]]];
	return models;
}

- (void)updateRows {
	self.list.models = [self buildRowModels];
	[self refreshScreen];
}

#pragma mark - descriptor source

- (NSString *)passcodeText {
	return [[TGPasscodeLock shared] isSet] ? TGStr_PrivacySettings_PasscodeOn() : TGStr_PrivacySettings_PasscodeOff();
}

- (NSString *)twoStepText {
	if (!self.passwordLoaded)
		return @"...";
	return self.passwordOn ? TGStr_PrivacySettings_PasscodeOn() : TGStr_PrivacySettings_PasscodeOff();
}

- (NSString *)loginEmailText {
	if (!self.passwordLoaded)
		return @"...";
	return self.loginEmailPattern ?: TGStr_PrivacySettings_PasscodeOff();
}

- (NSInteger)autoDeleteSeconds {
	return _autoDeleteSeconds;
}

- (NSInteger)accountTtlDays {
	return _accountTtlDays;
}

- (void)openBlockedUsers {
	[self.navigationController pushViewController:[[TGBlockedUsersViewController alloc] init] animated:YES];
}

- (void)openConnectedWebsites {
	[self.navigationController pushViewController:[[TGConnectedWebsitesViewController alloc] init] animated:YES];
}

- (void)openPasscode {
	[self.navigationController pushViewController:[[TGPasscodeViewController alloc] init] animated:YES];
}

- (void)openTwoStep {
	[self.navigationController pushViewController:[[TGTwoStepViewController alloc] init] animated:YES];
}

- (void)selectModel:(TGPrivacyRowModel *)model {
	if (model.isRule) {
		[self.navigationController pushViewController:[[TGPrivacyRuleViewController alloc] initWithSetting:model.setting] animated:YES];
		return;
	}
	if (model.isCloseFriends) {
		[self.navigationController pushViewController:[[TGCloseFriendsController alloc] initWithBridge:[[TGCloseFriendsScreenBridge alloc] init]] animated:YES];
		return;
	}
	if (model.isHiddenStories)
		[self.navigationController pushViewController:[[TGHiddenStoriesViewController alloc] init] animated:YES];
}

- (void)chooseAutoDelete:(NSInteger)picked {
	NSInteger previous = self.autoDeleteSeconds;
	self.autoDeleteSeconds = picked;
	__weak typeof(self) weakSelf = self;
	[TGPrivacyService setDefaultMessageAutoDeleteTime:[[TDMessageAutoDeleteTime alloc] initWithTime:(int32_t)picked] completion:^(TDOk *result, TDError *error) {
		BOOL ok = !error;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (ok || !strongSelf)
			return;
		strongSelf.autoDeleteSeconds = previous;
		[strongSelf updateRows];
		TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
	}];
}

- (void)chooseAccountTtl:(NSInteger)days {
	NSInteger previousDays = self.accountTtlDays;
	BOOL previouslyLoaded = self.accountTtlLoaded;
	self.accountTtlDays = days;
	self.accountTtlLoaded = YES;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setAccountTtlDays:days completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!error || !strongSelf)
			return;
		strongSelf.accountTtlDays = previousDays;
		strongSelf.accountTtlLoaded = previouslyLoaded;
		[strongSelf updateRows];
		TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
	}];
}

- (void)applyReadDateShown:(BOOL)shown {
	if (shown == self.readDateShown && self.readDateLoaded)
		return;
	BOOL previous = self.readDateShown;
	BOOL previouslyLoaded = self.readDateLoaded;
	self.readDateShown = shown;
	self.readDateLoaded = YES;
	[self updateRows];

	__weak typeof(self) weakSelf = self;
	[TGPrivacyService setReadDatePrivacySettings:[[TDReadDatePrivacySettings alloc] initWithShowReadDate:shown] completion:^(TDOk *ok, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!error || !strongSelf)
			return;
		strongSelf.readDateShown = previous;
		strongSelf.readDateLoaded = previouslyLoaded;
		[strongSelf updateRows];
		TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
	}];
}

- (void)applyNewChatsFromEverybody:(NSInteger)value {
	BOOL fromEverybody = value == 1;
	if (fromEverybody == self.newChatsFromEverybody && self.newChatsLoaded)
		return;
	BOOL previous = self.newChatsFromEverybody;
	BOOL previouslyLoaded = self.newChatsLoaded;
	self.newChatsFromEverybody = fromEverybody;
	self.newChatsLoaded = YES;
	[self updateRows];

	__weak typeof(self) weakSelf = self;
	[TGPrivacyService setNewChatPrivacyAllowsUnknownUsers:fromEverybody completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!error || !strongSelf)
			return;
		strongSelf.newChatsFromEverybody = previous;
		strongSelf.newChatsLoaded = previouslyLoaded;
		[strongSelf updateRows];
		TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
	}];
}

- (void)setSensitiveContent:(BOOL)on {
	BOOL previous = self.sensitiveOn;
	self.sensitiveOn = on;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setOptionNamed:@"ignore_sensitive_content_restrictions" value:TGNetworkOptionBoolean(on) completion:^(__unused TDOk *ok, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (error) {
			strongSelf.sensitiveOn = previous;
			[strongSelf updateRows];
			TGPrivacyComplain(TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()));
			return;
		}
		[TGPrivacyService setIgnoresSensitiveContentRestrictions:on];
	}];
}

#pragma mark - flows

- (void)confirmAccountDeletion {
	__weak typeof(self) weakSelf = self;
	[TGActionSheet confirmDestructiveWithTitle:TGStr_DeleteAccount_ConfirmationAlertText()
							  destructiveTitle:TGStr_Common_Delete()
										fromRect:[self rectForRowWithIdentifier:@"section4_row2"] inView:self.tableView
									completion:^{
										[weakSelf beginAccountDeletion];
									}
									 cancelled:nil];
}

- (void)beginAccountDeletion {
	__weak typeof(self) weakSelf = self;
	[TGPasswordService passwordStateWithCompletion:^(TDPasswordState *state) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!state) {
			TGPrivacyComplain(TGStr_DeleteAccount_CouldNotBeDeletedMessage());
			return;
		}
		if (state.hasPassword) {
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
	[TGAccountInfoService deleteAccountWithReason:@"Deleted from Settings" password:password completion:^(__unused TDOk *ok, TDError *error) {
		if (!error)
			return;
		if (step)
			[step refuseWithMessage:TGStr_TwoStepAuth_ThatPasswordIsWrong()];
		else
			TGPrivacyComplain(TGStr_DeleteAccount_CouldNotBeDeletedMessage());
	}];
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
		[TGAccountInfoService setLoginEmailAddress:text
									 completion:^(TDEmailAddressAuthenticationCodeInfo *info, TDError *error) {
										 __strong typeof(weakSelf) strongSelf = weakSelf;
										 if (!strongSelf)
											 return;
										 if (error || !info.emailAddressPattern.length) {
											 [sender refuseWithMessage:TGStr_Login_EmailNotAllowedError()];
											 return;
										 }
										 [sender setBusy:NO];
										 [strongSelf askLoginEmailCodeSentTo:info.emailAddressPattern length:info.length];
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
		[TGAccountInfoService checkLoginEmailAddressCode:text completion:^(TDError *error) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[sender refuseWithMessage:TGStr_Login_WrongCodeError()];
				return;
			}
			[strongSelf.navigationController popToViewController:strongSelf animated:YES];
			[strongSelf reload];
		}];
	};
	step.onSkip = ^{
		[TGAccountInfoService resendLoginEmailAddressCodeWithCompletion:
				^(TDEmailAddressAuthenticationCodeInfo *info, TDError *error) {
					TGPrivacyComplain(!error && info.emailAddressPattern.length
							? TGStr_TwoStepAuth_SetupResendEmailCodeAlert()
							: TGStr_PrivacySettings_CodeCouldNotBeSentAgain());
				}];
	};
	[self.navigationController pushViewController:step animated:YES];
}

@end
