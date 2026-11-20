#import "TDLib.h"
#import "TGClient+Network.h"
#import "TGNetworkDerivation.h"
#import "TGEditProfileViewController.h"
#import "TGEditProfileScreen.h"
#import "TGEditProfileHintData.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Account.h"
#import "TGClient+Contacts.h"
#import "TGClient+TDSenders.h"
#import "TGPremiumService.h"
#import "TGTheme.h"
#import "TGHexColour.h"
#import "TGAlertView.h"
#import "TGAccountInfoService.h"
#import "TGFriendlyError.h"
#import "TGSettingsService.h"

static const CGFloat kUsernameHintRowHeight = 26.0f;
static const NSTimeInterval kUsernameCheckDelay = 0.5;

@interface TGEditProfileViewController () <TGEditProfileScreenSource>
@property (nonatomic, copy) NSString *firstName;
@property (nonatomic, copy) NSString *lastName;
@property (nonatomic, copy) NSString *username;
@property (nonatomic, copy) NSString *bio;
@property (nonatomic, copy) NSString *loadedBio;
@property (nonatomic, assign) BOOL bioEdited;
@property (nonatomic, assign) BOOL saving;
@property (nonatomic, copy) NSString *usernameHintText;
@property (nonatomic, assign) BOOL usernameHintAvailable;
@property (nonatomic, assign) BOOL checkingUsername;
@property (nonatomic, assign) NSInteger bioLengthMax;
@end

@implementation TGEditProfileViewController

- (instancetype)init {
	self = [super init];
	if (self == nil)
		return nil;

	NSDictionary *me = [TGSettingsService me];
	if (![me isKindOfClass:NSDictionary.class])
		me = @{};
	self.firstName = [self stringValue:me[@"first_name"]];
	self.lastName = [self stringValue:me[@"last_name"]];
	self.username = [self stringValue:me[@"username"]];
	self.bio = @"";
	self.loadedBio = @"";
	self.usernameHintText = @"";
	self.bioLengthMax = 70;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService bioForCurrentUserWithCompletion:^(TDFormattedText *formattedBio, TDError *error) {
		TGEditProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[strongSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) title:TGStr_EditProfile_BioAlertTitle()];
			return;
		}
		NSString *bio = formattedBio.text;
		strongSelf.loadedBio = bio;
		if (!strongSelf.bioEdited)
			strongSelf.bio = bio;
		[strongSelf refreshScreen];
	}];
	[TGPremiumService optionWithName:@"bio_length_max" completion:^(TDOptionValue *value, TDError *error) {
		TGEditProfileViewController *strongSelf = weakSelf;
		NSNumber *lengthMax = error ? nil : TGNetworkOptionNumber(value);
		if (!strongSelf || lengthMax.integerValue <= 0)
			return;
		strongSelf.bioLengthMax = lengthMax.integerValue;
		[strongSelf refreshScreen];
	}];
}

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
}

- (NSString *)stringValue:(id)value {
	return [value isKindOfClass:NSString.class] ? value : nil;
}

- (NSString *)trimmed:(NSString *)text {
	if (![text isKindOfClass:NSString.class])
		return @"";
	return [text stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (NSString *)typedUsername {
	return [[self trimmed:self.username]
		stringByReplacingOccurrencesOfString:@"@"
								  withString:@""];
}

- (NSString *)savedUsername {
	NSDictionary *me = [TGSettingsService me];
	if (![me isKindOfClass:NSDictionary.class])
		return @"";
	return [me[@"username"] isKindOfClass:NSString.class] ? me[@"username"] : nil;
}

#pragma mark - screen source

- (BOOL)canSave {
	return !self.saving && [self trimmed:self.firstName].length > 0;
}

- (NSArray *)nameRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *first = [[[TGTableRow textRowWithIdentifier:@"first"
													  title:@""
													   text:self.firstName
												placeholder:TGStr_Login_InfoFirstNamePlaceholder()
													numeric:NO
													 secure:NO
													changed:^(NSString *text) {
														TGEditProfileViewController *strongSelf = weakSelf;
														strongSelf.firstName = text;
														[strongSelf refreshScreen];
													}] limitedToLength:64] returningToNext];
	TGTableRow *last = [[[TGTableRow textRowWithIdentifier:@"last"
													 title:@""
													  text:self.lastName
											   placeholder:TGStr_Login_InfoLastNamePlaceholder()
												   numeric:NO
													secure:NO
												   changed:^(NSString *text) {
													   TGEditProfileViewController *strongSelf = weakSelf;
													   strongSelf.lastName = text;
													   [strongSelf refreshScreen];
												   }] limitedToLength:64] returningToNext];
	return @[first, last];
}

- (NSArray *)usernameRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *field = [[[[TGTableRow textRowWithIdentifier:@"username"
													   title:@""
														text:self.username
												 placeholder:@"username"
													 numeric:NO
													  secure:NO
													 changed:^(NSString *text) {
														 TGEditProfileViewController *strongSelf = weakSelf;
														 strongSelf.username = text;
														 [strongSelf usernameTyped];
													 }] sanitizedWith:TGTableTextSanitizerUsername] limitedToLength:32] returningToNext];
	TGEditProfileHintData *hint = [TGEditProfileHintData dataWithText:self.usernameHintText
															   colour:[self usernameHintColour]];
	TGTableRow *hintRow = [TGTableRow componentRowWithIdentifier:@"username.hint"
														  height:(NSInteger)kUsernameHintRowHeight
															data:hint];
	return @[field, hintRow];
}

- (NSArray *)bioRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *bio = [[TGTableRow textRowWithIdentifier:@"bio"
												   title:@""
													text:self.bio
											 placeholder:TGStr_Settings_About_PrivacyHelpEmpty()
												 numeric:NO
												  secure:NO
												 changed:^(NSString *text) {
													 TGEditProfileViewController *strongSelf = weakSelf;
													 strongSelf.bio = text;
													 strongSelf.bioEdited = YES;
													 [strongSelf refreshScreen];
												 }] limitedToLength:self.bioLengthMax];
	return @[bio];
}

- (void)save {
	if (self.saving)
		return;
	[self.view endEditing:YES];

	NSString *first = [self trimmed:self.firstName];
	NSString *last = [self trimmed:self.lastName];
	if (first.length == 0) {
		[self showMessage:TGStr_EditProfile_FirstNameRequiredMessage() title:TGStr_EditProfile_NameAlertTitle()];
		return;
	}

	NSString *username = [self typedUsername];
	NSDictionary *me = [TGSettingsService me];
	if (![me isKindOfClass:NSDictionary.class])
		me = @{};
	NSString *currentFirst = [self trimmed:me[@"first_name"]];
	NSString *currentLast = [self trimmed:me[@"last_name"]];
	NSString *currentUsername = [me[@"username"] isKindOfClass:NSString.class]
		? me[@"username"]
		: @"";
	BOOL usernameChanged = ![username isEqualToString:currentUsername];

	if (usernameChanged && username.length > 0) {
		NSString *problem = [self problemWithUsername:username];
		if (problem) {
			[self showMessage:problem title:TGStr_EditProfile_UsernameAlertTitle()];
			return;
		}
	}

	BOOL nameChanged = ![first isEqualToString:currentFirst] || ![last isEqualToString:currentLast];
	NSString *bio = [self trimmed:self.bio];
	BOOL bioChanged = ![bio isEqualToString:self.loadedBio];

	self.saving = YES;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	__block BOOL nameOk = YES;
	__block BOOL bioOk = YES;
	__block NSInteger pending = (nameChanged ? 1 : 0) + (bioChanged ? 1 : 0);

	void (^continueSaving)(void) = ^{
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (pending > 0)
			return;
		if (!nameOk || !bioOk) {
			strongSelf.saving = NO;
			[strongSelf refreshScreen];
			if (!nameOk)
				[strongSelf showMessage:TGStr_Settings_TelegramWouldNotTakeThatName()
								  title:TGStr_EditProfile_NameAlertTitle()];
			else
				[strongSelf showMessage:TGStr_EditProfile_TelegramWouldNotTakeThatBio()
								  title:TGStr_EditProfile_BioAlertTitle()];
			return;
		}
		if (bioChanged)
			strongSelf.loadedBio = bio;

		if (!usernameChanged) {
			strongSelf.saving = NO;
			[strongSelf refreshScreen];
			[strongSelf.navigationController popViewControllerAnimated:YES];
			return;
		}

		[TGAccountInfoService setUsername:username completion:^(__unused TDOk *ok, TDError *error) {
			typeof(self) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			innerSelf.saving = NO;
			[innerSelf refreshScreen];
			if (!error) {
				[innerSelf.navigationController popViewControllerAnimated:YES];
			} else {
				[innerSelf showMessage:TGStr_EditProfile_UsernameNotAvailableMessage()
								  title:TGStr_EditProfile_UsernameAlertTitle()];
			}
		}];
	};

	if (nameChanged) {
		[TGAccountInfoService setFirstName:first lastName:last completion:^(TDError *error) {
			nameOk = !error;
			pending--;
			continueSaving();
		}];
	}
	if (bioChanged) {
		[TGAccountInfoService setBio:bio completion:^(__unused TDOk *ok, TDError *error) {
			bioOk = !error;
			pending--;
			continueSaving();
		}];
	}
	if (pending == 0)
		continueSaving();
}

#pragma mark - username

- (void)usernameTyped {
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(checkTypedUsername)
											   object:nil];
	NSString *typed = [self typedUsername];
	if (!typed.length || [typed isEqualToString:[self savedUsername]]) {
		self.checkingUsername = NO;
		[self showUsernameHint:nil available:NO];
		return;
	}
	NSString *problem = [self shortProblemWithUsername:typed];
	if (problem) {
		self.checkingUsername = NO;
		[self showUsernameHint:problem available:NO];
		return;
	}
	self.checkingUsername = YES;
	[self showUsernameHint:TGStr_EditProfile_UsernameHintChecking() available:NO];
	[self performSelector:@selector(checkTypedUsername) withObject:nil
			   afterDelay:kUsernameCheckDelay];
}

- (void)checkTypedUsername {
	NSString *typed = [self typedUsername];
	if (!typed.length || [self problemWithUsername:typed])
		return;
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService checkUsernameAvailable:typed completion:^(NSString *status, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![[strongSelf typedUsername] isEqualToString:typed])
			return;
		if (error != nil) {
			strongSelf.checkingUsername = NO;
			[strongSelf showUsernameHint:TGStr_EditProfile_UsernameHintCheckFailed() available:NO];
			return;
		}
		[strongSelf applyUsernameStatus:status forUsername:typed];
	}];
}

- (void)applyUsernameStatus:(NSString *)status forUsername:(NSString *)username {
	self.checkingUsername = NO;
	if ([status isEqualToString:@"ok"]) {
		[self showUsernameHint:TGStr_EditProfile_UsernameHintAvailableFormat(username)
					 available:YES];
		return;
	}
	if ([status isEqualToString:@"occupied"]) {
		[self showUsernameHint:TGStr_EditProfile_UsernameHintTakenFormat(username)
					 available:NO];
		return;
	}
	if ([status isEqualToString:@"purchasable"]) {
		[self showUsernameHint:TGStr_EditProfile_UsernameHintPurchasable()
					 available:NO];
		return;
	}
	if ([status isEqualToString:@"too_many"]) {
		[self showUsernameHint:TGStr_EditProfile_UsernameHintTooManyLinks()
					 available:NO];
		return;
	}
	if ([status isEqualToString:@"invalid"]) {
		[self showUsernameHint:TGStr_EditProfile_UsernameHintInvalid() available:NO];
		return;
	}
	if ([status isEqualToString:@"unavailable"]) {
		[self showUsernameHint:TGStr_EditProfile_UsernameHintUnavailable() available:NO];
		return;
	}
	[self showUsernameHint:TGStr_EditProfile_UsernameHintCheckFailed() available:NO];
}

- (NSString *)shortProblemWithUsername:(NSString *)username {
	if (username.length < 5)
		return TGStr_EditProfile_UsernameShortAtLeast5();
	if (username.length > 32)
		return TGStr_EditProfile_UsernameShortAtMost32();
	unichar first = [username characterAtIndex:0];
	if (!((first >= 'a' && first <= 'z') || (first >= 'A' && first <= 'Z')))
		return TGStr_EditProfile_UsernameShortMustBeginWithLetter();
	for (NSInteger i = 0; i < username.length; i++) {
		unichar c = [username characterAtIndex:i];
		BOOL ok = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_';
		if (!ok)
			return TGStr_EditProfile_UsernameShortLettersDigitsOnly();
	}
	return nil;
}

- (void)showUsernameHint:(NSString *)text available:(BOOL)available {
	self.usernameHintText = text;
	self.usernameHintAvailable = available;
	[self refreshScreen];
}

- (UIColor *)usernameHintColour {
	if (self.checkingUsername)
		return [[TGTheme shared] secondaryTextColour];
	return self.usernameHintAvailable
		? TGColourFromHex(0x27a327)
		: TGColourFromHex(0xb82121);
}

- (NSString *)problemWithUsername:(NSString *)username {
	if (username.length < 5)
		return TGStr_EditProfile_UsernameProblemTooShort();
	if (username.length > 32)
		return TGStr_EditProfile_UsernameProblemTooLong();
	unichar first = [username characterAtIndex:0];
	if (!((first >= 'a' && first <= 'z') || (first >= 'A' && first <= 'Z')))
		return TGStr_EditProfile_UsernameProblemMustBeginWithLetter();
	for (NSInteger i = 0; i < username.length; i++) {
		unichar c = [username characterAtIndex:i];
		BOOL ok = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_';
		if (!ok)
			return TGStr_EditProfile_UsernameProblemInvalidCharacters();
	}
	return nil;
}

- (void)showMessage:(NSString *)message title:(NSString *)title {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:title message:message delegate:nil
										  cancelButtonTitle:TGStr_Common_OK()
										  otherButtonTitles:nil];
	[alert show];
}

@end
