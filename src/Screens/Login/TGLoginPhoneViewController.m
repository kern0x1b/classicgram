#import "TGLoginPhoneViewController.h"
#import "TGLoginPhoneBridge.h"
#import "TGLoginPhoneContent.h"
#import "TGLoginCountryPresenter.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGPhoneFormat.h"
#import "TGLoginPhoneFormat.h"
#import "TGLoginService.h"
#import "TGAccountManager.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TDLib.h"

static const NSInteger kLoginPhoneExistingAccountAlertTag = 92;

@interface TGLoginPhoneViewController () <TGLoginPhoneBridge, UIAlertViewDelegate>

@property (nonatomic, strong) TGLoginSession *session;
@property (nonatomic, copy) NSString *countryCodeText;
@property (nonatomic, copy) NSString *phoneText;
@property (nonatomic, copy) NSString *countryName;
@property (nonatomic, assign) BOOL countryMatched;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, assign) NSInteger slotToSwitchTo;
@property (nonatomic, strong) TGActionSheet *cancelSheet;

@end

@implementation TGLoginPhoneViewController

- (instancetype)initWithSession:(TGLoginSession *)session {
	self = [super init];
	if (self) {
		self.bridge = self;
		_session = session;
		_session.currentStep = TGLoginStepPhone;
		_countryCodeText = [TGLoginSession dialCodeForCountryId:[self currentCountryId]] ?: @"+1";
		_countryName = [self countryNameForId:[self currentCountryId]];
		_countryMatched = [TGLoginSession dialCodeForCountryId:[self currentCountryId]] != nil;
		_phoneText = @"";
		_slotToSwitchTo = -1;
	}
	return self;
}

#pragma mark - country and number helpers

- (NSString *)currentCountryId {
	NSString *countryId = [[NSLocale currentLocale] objectForKey:NSLocaleCountryCode];
	return countryId != nil ? [countryId uppercaseString] : nil;
}

- (NSString *)countryNameForId:(NSString *)countryId {
	if (countryId.length == 0)
		return TGStr_Login_SelectCountry_Title();
	NSString *name = [[NSLocale currentLocale] displayNameForKey:NSLocaleCountryCode value:countryId];
	return name.length > 0 ? name : countryId;
}

- (NSString *)formattedPhoneForDigits:(NSString *)nationalDigits {
	return [TGLoginPhoneFormat formatNationalNumber:nationalDigits dialDigits:[TGLoginSession digitsOnly:self.countryCodeText]];
}

// Names the country the calling code belongs to, or says the code is missing or wrong.
- (void)updateCountryNameForDialCode {
	NSString *dial = self.countryCodeText;
	NSString *countryId = dial.length >= 2 ? [TGLoginSession countryIdForDialCode:dial preferring:[self currentCountryId]] : nil;
	if (countryId != nil) {
		self.countryName = [self countryNameForId:countryId];
		self.countryMatched = YES;
		return;
	}
	self.countryName = dial.length <= 1 ? TGStr_Login_CountryCode() : TGStr_Login_InvalidCountryCode();
	self.countryMatched = NO;
}

- (void)queryNumberInfoIfNeeded {
	NSString *dialDigits = [TGLoginSession digitsOnly:self.countryCodeText];
	NSString *national = [TGLoginSession digitsOnly:self.phoneText];
	if (dialDigits.length == 0 || national.length < 4)
		return;
	NSString *prefix = [TGLoginSession fullPhoneForDialDigits:dialDigits nationalDigits:national];
	if ([prefix isEqualToString:self.session.lastQueriedPhonePrefix])
		return;
	self.session.lastQueriedPhonePrefix = prefix;

	__weak TGLoginPhoneViewController *weakSelf = self;
	[TGLoginService phoneNumberInfoWithPhoneNumberPrefix:prefix completion:^(TDPhoneNumberInfo *info, TDError *error) {
		TGLoginPhoneViewController *strongSelf = weakSelf;
		if (strongSelf == nil || ![prefix isEqualToString:strongSelf.session.lastQueriedPhonePrefix])
			return;

		NSString *callingCode = error ? nil : info.countryCallingCode;
		if ([callingCode isKindOfClass:[NSString class]] && callingCode.length > 0 &&
				![callingCode isEqualToString:[TGLoginSession digitsOnly:strongSelf.countryCodeText]])
			return;

		NSString *countryName = error ? nil : info.country.name;
		if ([countryName isKindOfClass:[NSString class]] && countryName.length > 0) {
			strongSelf.countryName = countryName;
			strongSelf.countryMatched = YES;
		} else {
			[strongSelf updateCountryNameForDialCode];
		}
		[strongSelf refreshScreen];
	}];
}

- (BOOL)canNext {
	return [TGLoginSession hasSubmittableInput:[self.phoneText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]
									   forStep:TGLoginStepPhone
									codeIsText:NO
							expectedCodeLength:0
								   countryCode:self.countryCodeText];
}

- (NSInteger)slotAlreadyHoldingPhoneDigits:(NSString *)digits {
	if (!digits.length)
		return -1;
	for (NSDictionary *account in [[TGAccountManager shared] accounts]) {
		NSString *known = account[@"phone"];
		if (![known isKindOfClass:[NSString class]])
			continue;
		if ([[TGLoginSession digitsOnly:known] isEqualToString:digits])
			return [account[@"slot"] integerValue];
	}
	return -1;
}

- (NSString *)messageForError:(NSString *)genericMessage retryAfterSeconds:(NSInteger)retryAfterSeconds {
	if (retryAfterSeconds < 0)
		return genericMessage;
	return TGStr_Login_FloodWait(retryAfterSeconds);
}

- (void)showMessage:(NSString *)message {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:@""
													message:message
												   delegate:nil
										  cancelButtonTitle:TGStr_Common_OK()
										  otherButtonTitles:nil];
	[alert show];
}

#pragma mark - bridge

- (TGLoginPhoneContent *)content {
	TGLoginPhoneContent *content = [[TGLoginPhoneContent alloc] init];
	NSString *dialDigits = [TGLoginSession digitsOnly:self.countryCodeText];
	NSString *national = [TGLoginSession digitsOnly:self.phoneText];
	if (dialDigits.length > 0 && national.length > 0)
		content.title = [NSString stringWithFormat:@"+%@ %@", dialDigits, [self formattedPhoneForDigits:national]];
	else
		content.title = TGStr_Login_PhoneTitle();
	content.notice = TGStr_Login_PhoneAndCountryHelp();
	content.countryName = self.countryName;
	content.countryCode = self.countryCodeText;
	content.phone = self.phoneText;
	content.canNext = [self canNext] && !self.busy;
	content.busy = self.busy;
	content.cancellable = self.cancellable;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	if (!self.session.didPrefillGuessedCountry && !self.session.countryCodeEdited) {
		self.session.didPrefillGuessedCountry = YES;
		__weak TGLoginPhoneViewController *weakSelf = self;
		[TGLoginService countryCodeWithCompletion:^(TDText *text, TDError *error) {
			TGLoginPhoneViewController *strongSelf = weakSelf;
			NSString *countryId = error ? nil : [text.text uppercaseString];
			if (strongSelf == nil || countryId.length == 0) {
				strongSelf.session.didPrefillGuessedCountry = NO;
				return;
			}
			if (strongSelf.session.countryCodeEdited || [TGLoginSession digitsOnly:strongSelf.phoneText].length > 0)
				return;
			NSString *dial = [TGLoginSession dialCodeForCountryId:countryId];
			if (dial.length == 0)
				return;
			strongSelf.countryCodeText = dial;
			strongSelf.countryName = [strongSelf countryNameForId:countryId];
			strongSelf.countryMatched = YES;
			[strongSelf refreshScreen];
		}];
	}
	completion(nil);
}

// The navigation bar's Cancel raises a confirmation sheet rather than leaving at once.
- (void)cancel {
	NSArray *actions = @[
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"stop" type:TGActionSheetActionTypeDestructive],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Login_CancelPhoneVerificationContinue() action:@"continue" type:TGActionSheetActionTypeCancel]
	];
	self.cancelSheet = [[TGActionSheet alloc] initWithTitle:nil actions:actions actionBlock:^(TGLoginPhoneViewController *target, NSString *action) {
		if ([action isEqualToString:@"stop"] && target.onCancelled)
			target.onCancelled();
	} target:self];
	[self.cancelSheet showInView:self.view];
}

- (void)countryPressed {
	__weak TGLoginPhoneViewController *weakSelf = self;
	[TGLoginCountryPresenter presentPickerFrom:self
								  cancelTarget:self
								  cancelAction:@selector(dismissCountryPicker)
										onPick:^(NSString *name, NSString *flag, NSString *dialCode) {
											TGLoginPhoneViewController *strongSelf = weakSelf;
											if (strongSelf == nil)
												return;
											if (name.length > 0) {
												strongSelf.countryName = name;
												strongSelf.countryMatched = YES;
											}
											if (dialCode.length > 0) {
												strongSelf.countryCodeText = dialCode;
												strongSelf.session.countryCodeEdited = YES;
												strongSelf.session.lastQueriedPhonePrefix = nil;
											}
											strongSelf.phoneText = [strongSelf formattedPhoneForDigits:[TGLoginSession digitsOnly:strongSelf.phoneText]];
											[strongSelf dismissViewControllerAnimated:YES completion:nil];
											[strongSelf refreshScreen];
										}];
}

- (void)dismissCountryPicker {
	[self dismissViewControllerAnimated:YES completion:nil];
}

- (void)countryCodeChanged:(NSString *)value {
	self.countryCodeText = value ?: @"";
	self.session.countryCodeEdited = YES;
	self.session.lastQueriedPhonePrefix = nil;
	[self updateCountryNameForDialCode];
	self.phoneText = [self formattedPhoneForDigits:[TGLoginSession digitsOnly:self.phoneText]];
	[self refreshScreen];
}

- (void)phoneChanged:(NSString *)value {
	NSString *digits = [TGLoginSession digitsOnly:value ?: @"" limit:15];
	self.phoneText = [self formattedPhoneForDigits:digits];
	[self refreshScreen];
}

// The field has ended editing: the number-info query runs then, as the old controller's did.
- (void)phoneEditingEnded {
	[self queryNumberInfoIfNeeded];
}

- (void)next {
	if (self.busy || ![self canNext])
		return;

	NSString *fullPhone = [TGLoginSession fullPhoneForDialDigits:[TGLoginSession digitsOnly:self.countryCodeText]
												  nationalDigits:[TGLoginSession digitsOnly:self.phoneText]];
	NSInteger existing = [self slotAlreadyHoldingPhoneDigits:[TGLoginSession digitsOnly:fullPhone]];
	if (existing >= 0) {
		self.slotToSwitchTo = existing;
		TGAlertView *alert = [[TGAlertView alloc] initWithTitle:nil
														message:TGStr_Login_PhoneNumberAlreadyAuthorized()
													   delegate:self
											  cancelButtonTitle:TGStr_Common_OK()
											  otherButtonTitles:TGStr_Login_PhoneNumberAlreadyAuthorizedSwitch(), nil];
		alert.tag = kLoginPhoneExistingAccountAlertTag;
		[alert show];
		return;
	}

	self.busy = YES;
	self.session.savedPhoneNumber = fullPhone;
	[self refreshScreen];

	__weak TGLoginPhoneViewController *weakSelf = self;
	[TGLoginService startLoginWithPhoneNumber:fullPhone
							  isCurrentNumber:NO
								   completion:^(TDError *error, NSInteger retryAfterSeconds) {
									   TGLoginPhoneViewController *strongSelf = weakSelf;
									   if (strongSelf == nil || !error)
										   return;
									   strongSelf.busy = NO;
									   [strongSelf refreshScreen];
									   [strongSelf showMessage:[strongSelf messageForError:TGStr_Login_UnknownError()
																		retryAfterSeconds:retryAfterSeconds]];
								   }];
}

#pragma mark - alert

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag != kLoginPhoneExistingAccountAlertTag)
		return;
	NSInteger slot = self.slotToSwitchTo;
	self.slotToSwitchTo = -1;
	if (buttonIndex != alertView.cancelButtonIndex && slot >= 0)
		dispatch_async(dispatch_get_main_queue(), ^{
			[[TGAccountManager shared] switchToSlotAbandoningAdd:slot];
		});
}

@end
