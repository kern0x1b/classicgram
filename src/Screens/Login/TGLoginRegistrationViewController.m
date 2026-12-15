#import "TGLoginRegistrationViewController.h"
#import "TGLoginCoordinator.h"
#import "TGLoginRegistrationBridge.h"
#import "TGLoginRegistrationContent.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGLoginService.h"
#import "TGAlertView.h"
#import "TDLib.h"

@interface TGLoginRegistrationViewController () <TGLoginRegistrationBridge, TGLoginStepBusy>

@property (nonatomic, strong) TGLoginSession *session;
@property (nonatomic, copy) NSString *firstNameText;
@property (nonatomic, copy) NSString *lastNameText;
@property (nonatomic, assign) BOOL busy;

@end

@implementation TGLoginRegistrationViewController

- (instancetype)initWithSession:(TGLoginSession *)session {
	self = [super init];
	if (self != nil) {
		_session = session;
		self.bridge = self;
		session.currentStep = TGLoginStepRegistration;
		_firstNameText = @"";
		_lastNameText = @"";
	}
	return self;
}

#pragma mark - Bridge

- (TGLoginRegistrationContent *)content {
	TGLoginRegistrationContent *content = [[TGLoginRegistrationContent alloc] init];
	content.title = TGStr_Login_InfoTitle();
	content.firstName = self.firstNameText ?: @"";
	content.firstNamePlaceholder = TGStr_Login_InfoFirstNamePlaceholder();
	content.lastName = self.lastNameText ?: @"";
	content.lastNamePlaceholder = TGStr_Login_InfoLastNamePlaceholder();
	content.doneTitle = TGStr_Common_Done();
	content.canDone = !self.busy && [TGLoginSession hasSubmittableInput:[TGLoginSession trimmedRegistrationName:self.firstNameText]
																 forStep:TGLoginStepRegistration
															  codeIsText:NO
													  expectedCodeLength:TGLoginDefaultCodeLength
															 countryCode:nil];
	content.busy = self.busy;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
	[self loadTerms];
}

- (void)back {
	if (self.busy)
		return;
	[self logOutAndLeave];
}

- (void)firstNameChanged:(NSString *)value {
	self.firstNameText = value ?: @"";
	[self refreshScreen];
}

- (void)lastNameChanged:(NSString *)value {
	self.lastNameText = value ?: @"";
	[self refreshScreen];
}

- (void)done {
	if (self.busy)
		return;

	NSString *firstName = [TGLoginSession trimmedRegistrationName:self.firstNameText];
	if (![TGLoginSession hasSubmittableInput:firstName
									 forStep:TGLoginStepRegistration
								  codeIsText:NO
						  expectedCodeLength:TGLoginDefaultCodeLength
								 countryCode:nil]) {
		[self shakeTextFields];
		[self focusRequestedField];
		return;
	}

	self.busy = YES;
	[self refreshScreen];
	NSString *lastName = [TGLoginSession trimmedRegistrationName:self.lastNameText];
	__weak TGLoginRegistrationViewController *weakSelf = self;
	[TGLoginService registerUserWithFirstName:firstName lastName:lastName completion:^(__unused TDOk *ok, TDError *error) {
		TGLoginRegistrationViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.busy = NO;
		[strongSelf refreshScreen];
		if (error)
			[strongSelf showMessage:TGStr_Login_UnknownError()];
	}];
}

#pragma mark - Terms

- (void)loadTerms {
	__weak TGLoginRegistrationViewController *weakSelf = self;
	[TGLoginService registrationTermsWithCompletion:^(TDTermsOfService *terms, TDError *error) {
		TGLoginRegistrationViewController *strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf.session.currentStep != TGLoginStepRegistration || error)
			return;
		[strongSelf applyTerms:terms];
	}];
}

- (void)applyTerms:(TDTermsOfService *)terms {
	NSString *text = terms.text.text;
	self.session.termsMinUserAge = terms.minUserAge;

	NSString *minAgeLine = terms.minUserAge > 0 ? TGStr_Login_TermsOfServiceMinAgeFormat((int)terms.minUserAge) : nil;
	NSString *message = [TGLoginSession termsPopupMessageWhenShown:terms.showPopup text:text minAgeLine:minAgeLine];
	if (message == nil)
		return;

	[self.view endEditing:YES];
	__weak TGLoginRegistrationViewController *weakSelf = self;
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:TGStr_Login_TermsOfServiceHeader()
													message:message
										  cancelButtonTitle:TGStr_Call_Decline()
											okButtonTitle:TGStr_Call_Accept()
											completionBlock:^(bool okButtonPressed) {
		TGLoginRegistrationViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (!okButtonPressed) {
			[strongSelf logOutAndLeave];
			return;
		}
		[strongSelf focusRequestedField];
	}];
	[alert show];
}

#pragma mark - Leaving

- (void)logOutAndLeave {
	__weak TGLoginRegistrationViewController *weakSelf = self;
	[TGLoginService logOutWithCompletion:^(__unused TDOk *ok, TDError *error) {
		TGLoginRegistrationViewController *strongSelf = weakSelf;
		if (strongSelf == nil || !error)
			return;
		[strongSelf showMessage:TGStr_Login_StartOverFailedMessage()];
	}];
	if (self.onBack)
		self.onBack();
}

- (void)showMessage:(NSString *)message {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:@""
													message:message
												   delegate:nil
										  cancelButtonTitle:TGStr_Common_OK()
										  otherButtonTitles:nil];
	[alert show];
}

@end
