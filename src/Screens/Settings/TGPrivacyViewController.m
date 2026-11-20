#import "TGPrivacyViewController.h"
#import "TDLib.h"
#import "TGNetworkDerivation.h"
#import "TGPrivacyScreen.h"
#import "TGAlertView.h"
#import "TGClient+ChatState.h"
#import "TGClient+Privacy.h"
#import "TGClient+Account.h"
#import "TGPrivacyRule.h"
#import "TGClient+Network.h"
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

@interface TGPrivacyViewController () <TGPrivacyScreenSource>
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
	self = [super init];
	if (self) {
		_ruleValues = [NSMutableDictionary dictionary];
	}
	return self;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self reload];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	for (NSString *setting in [TGClient privacySettingNames]) {
		[TGPrivacyService privacyRuleDetailed:setting completion:^(TGPrivacyRule *rule, TDError *error) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf || error)
				return;
			if (rule.value)
				strongSelf.ruleValues[setting] = rule.value;
			else
				[strongSelf.ruleValues removeObjectForKey:setting];
			[strongSelf refreshScreen];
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
		[strongSelf refreshScreen];
	}];

	[TGPrivacyService defaultAutoDeleteSecondsWithCompletion:^(NSInteger seconds, BOOL failed) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.autoDeleteLoaded = !failed;
		strongSelf.autoDeleteFailed = failed;
		strongSelf.autoDeleteSeconds = failed ? strongSelf.autoDeleteSeconds : seconds;
		[strongSelf refreshScreen];
	}];

	[TGStarsService newChatPrivacySettingsWithCompletion:^(TDNewChatPrivacySettings *settings, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		strongSelf.newChatsLoaded = YES;
		strongSelf.newChatsFromEverybody = settings.allowNewChatsFromUnknownUsers;
		[strongSelf refreshScreen];
	}];

	[TGSettingsService accountTtlWithCompletion:^(BOOL ok, NSInteger days) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !ok)
			return;
		strongSelf.accountTtlLoaded = YES;
		strongSelf.accountTtlDays = days;
		[strongSelf refreshScreen];
	}];

	[TGPrivacyService readDatePrivacySettingsWithCompletion:^(TDReadDatePrivacySettings *settings, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		strongSelf.readDateLoaded = YES;
		strongSelf.readDateShown = settings.showReadDate;
		[strongSelf refreshScreen];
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

- (UIViewController *)blockedUsersController {
	return [[TGBlockedUsersViewController alloc] init];
}

- (UIViewController *)connectedWebsitesController {
	return [[TGConnectedWebsitesViewController alloc] init];
}

- (UIViewController *)passcodeController {
	return [[TGPasscodeViewController alloc] init];
}

- (UIViewController *)twoStepController {
	return [[TGTwoStepViewController alloc] init];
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
		[strongSelf refreshScreen];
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
		[strongSelf refreshScreen];
		TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
	}];
}

- (NSArray *)privacyRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSString *setting in self.settings) {
		NSString *name = setting;
		NSString *identifier = [@"rule_" stringByAppendingString:setting];
		[rows addObject:[TGTableRow disclosureRowWithIdentifier:identifier
														  title:[TGClient titleForPrivacySetting:setting]
														 detail:[self shortTitleForValue:self.ruleValues[setting]]
														 action:^{
															 TGPrivacyViewController *strongSelf = weakSelf;
															 [strongSelf.navigationController pushViewController:[[TGPrivacyRuleViewController alloc] initWithSetting:name] animated:YES];
														 }]];
	}

	NSArray *newChatOptions = @[ [TGTableOption optionWithTitle:TGStr_PrivacySettings_LastSeenEverybody() value:1],
		[TGTableOption optionWithTitle:TGStr_PrivacySettings_LastSeenContacts() value:0] ];
	TGTableRow *newChats = [TGTableRow choiceRowWithIdentifier:@"new_chats"
														 title:TGStr_Privacy_Messages_SectionTitle()
													   current:(self.newChatsLoaded && self.newChatsFromEverybody) ? 1 : 0
													   options:newChatOptions
														choose:^(NSInteger value) {
															[weakSelf applyNewChatsFromEverybody:value == 1];
														}];
	newChats.enabled = self.newChatsLoaded;
	if (!self.newChatsLoaded)
		newChats.detail = @"...";
	[rows addObject:newChats];

	TGTableRow *readDate = [TGTableRow switchRowWithIdentifier:@"read_date"
														 title:TGStr_Settings_Privacy_ReadTime()
															on:self.readDateLoaded && self.readDateShown
													   changed:^(BOOL on) {
														   [weakSelf applyReadDateShown:on];
													   }];
	readDate.enabled = self.readDateLoaded;
	[rows addObject:readDate];

	[rows addObject:[TGTableRow disclosureRowWithIdentifier:@"close_friends"
													  title:TGStr_Story_Privacy_CategoryCloseFriends()
													 detail:@""
													 action:^{
														 TGPrivacyViewController *strongSelf = weakSelf;
														 [strongSelf.navigationController pushViewController:[[TGCloseFriendsController alloc] initWithBridge:[[TGCloseFriendsScreenBridge alloc] init]] animated:YES];
													 }]];

	[rows addObject:[TGTableRow disclosureRowWithIdentifier:@"hidden_stories"
													  title:TGStr_Story_Privacy_HideMyStoriesFrom()
													 detail:@""
													 action:^{
														 TGPrivacyViewController *strongSelf = weakSelf;
														 [strongSelf.navigationController pushViewController:[[TGHiddenStoriesViewController alloc] init] animated:YES];
													 }]];

	TGTableRow *sensitive = [TGTableRow switchRowWithIdentifier:@"sensitive_content"
														  title:TGStr_SensitiveContent_ShowInChats()
															 on:[TGPrivacyService ignoresSensitiveContentRestrictions]
														changed:^(BOOL on) {
															[TGSettingsService setOptionNamed:@"ignore_sensitive_content_restrictions"
																						value:TGNetworkOptionBoolean(on)
																						completion:^(__unused TDOk *ok, TDError *error) {
																							TGPrivacyViewController *strongSelf = weakSelf;
																							if (error) {
																								TGPrivacyComplain(TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()));
																								[strongSelf refreshScreen];
																								return;
																							}
																							[TGClient shared].ignoresSensitiveContentRestrictions = on;
																						}];
														}];
	sensitive.enabled = [TGPrivacyService canIgnoreSensitiveContentRestrictions];
	[rows addObject:sensitive];
	return rows;
}

#pragma mark - flows

- (void)applyReadDateShown:(BOOL)shown {
	if (shown == self.readDateShown && self.readDateLoaded)
		return;
	BOOL previous = self.readDateShown;
	BOOL previouslyLoaded = self.readDateLoaded;
	self.readDateShown = shown;
	self.readDateLoaded = YES;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGPrivacyService setReadDatePrivacySettings:[[TDReadDatePrivacySettings alloc] initWithShowReadDate:shown] completion:^(TDOk *ok, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!error || !strongSelf)
			return;
		strongSelf.readDateShown = previous;
		strongSelf.readDateLoaded = previouslyLoaded;
		[strongSelf refreshScreen];
		TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
	}];
}

- (void)applyNewChatsFromEverybody:(BOOL)fromEverybody {
	if (fromEverybody == self.newChatsFromEverybody && self.newChatsLoaded)
		return;
	BOOL previous = self.newChatsFromEverybody;
	BOOL previouslyLoaded = self.newChatsLoaded;
	self.newChatsFromEverybody = fromEverybody;
	self.newChatsLoaded = YES;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGPrivacyService setNewChatPrivacyAllowsUnknownUsers:fromEverybody completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!error || !strongSelf)
			return;
		strongSelf.newChatsFromEverybody = previous;
		strongSelf.newChatsLoaded = previouslyLoaded;
		[strongSelf refreshScreen];
		TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
	}];
}

- (void)confirmAccountDeletion {
	__weak typeof(self) weakSelf = self;
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:TGStr_DeleteAccount_ConfirmationAlertDelete()
													message:TGStr_DeleteAccount_ConfirmationAlertText()
										  cancelButtonTitle:TGStr_Common_Cancel()
											okButtonTitle:TGStr_Common_Delete()
										 completionBlock:^(bool okButtonPressed) {
											 if (okButtonPressed)
												 [weakSelf beginAccountDeletion];
										 }];
	[alert show];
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
