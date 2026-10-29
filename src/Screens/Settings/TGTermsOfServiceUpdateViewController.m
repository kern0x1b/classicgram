#import "TGTermsOfServiceUpdateViewController.h"
#import "TGTermsOfServiceScreen.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+Account.h"
#import "TGClient+Privacy.h"
#import "TGClient+TDSenders.h"
#import "TDLib.h"
#import "TGTheme.h"
#import "TGSecurityStepViewController.h"
#import "TGRichText.h"
#import "TGWebViewController.h"

static const NSInteger kDeclineConfirmAlertTag = 1;

static void TGTermsOfServiceComplain(NSString *message) {
	UIAlertView *alert = [[UIAlertView alloc]
			initWithTitle:nil
				  message:message
				 delegate:nil
		cancelButtonTitle:TGStr_Common_OK()
		otherButtonTitles:nil];
	[alert show];
}

@interface TGTermsOfServiceUpdateViewController () <UIAlertViewDelegate, TGTermsOfServiceScreenSource>
@property (nonatomic, copy) NSString *termsId;
@property (nonatomic, strong) NSAttributedString *bodyText;
@property (nonatomic, assign) BOOL accepting;
@end

@implementation TGTermsOfServiceUpdateViewController

- (instancetype)init {
	__block __weak TGTermsOfServiceUpdateViewController *source = nil;
	self = [super initWithBuilder:^{ return TGTermsOfServiceScreenBuild(source); } style:TGTermsOfServiceScreenStyle()];
	if (self) {
		source = self;
		self.termsId = [[TGClient shared] pendingTermsOfServiceId];
		NSString *text = [[TGClient shared] pendingTermsOfServiceText];
		NSArray *entities = [[TGClient shared] pendingTermsOfServiceEntities];
		NSInteger minAge = [[TGClient shared] pendingTermsOfServiceMinAge];

		TGTheme *theme = [TGTheme shared];
		TGRichTextPalette *palette = [TGRichTextPalette
			paletteWithFont:[UIFont systemFontOfSize:14]
					 colour:[theme cellDetailColour]
				 linkColour:[theme groupedActionColour]
			   accentColour:[theme groupedActionColour]];
		palette.underlineLinks = YES;

		NSMutableString *combined = [NSMutableString string];
		if (text.length > 0)
			[combined appendString:text];
		if (minAge > 0) {
			if (combined.length > 0)
				[combined appendString:@"\n\n"];
			[combined appendString:TGStr_Login_TermsOfServiceMinAgeFormat((int)minAge)];
		}
		self.bodyText = TGRichTextBuild(combined, entities, palette, YES);
	}
	return self;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (BOOL)canAccept {
	return !self.accepting;
}

- (void)openLink:(NSDictionary *)link {
	NSString *kind = link[TGRichLinkKindKey];
	NSString *value = link[TGRichLinkValueKey];
	if (![kind isEqualToString:@"url"] || ![value isKindOfClass:NSString.class] || !value.length)
		return;
	[TGWebViewController openURLString:value fromViewController:self];
}

- (void)acceptTapped {
	self.accepting = YES;
	[self refreshScreen];
	NSString *termsId = self.termsId;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] tdAcceptTermsOfServiceWithTermsOfServiceId:(termsId ?: @"") completion:^(__unused TDOk *ok, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			strongSelf.accepting = NO;
			[strongSelf refreshScreen];
			TGTermsOfServiceComplain(TGStr_Login_UnknownError());
			return;
		}
		[[TGClient shared] clearPendingTermsOfService];
		[strongSelf dismissViewControllerAnimated:YES completion:nil];
	}];
}

- (void)confirmDecline {
	UIAlertView *alert = [[UIAlertView alloc]
			initWithTitle:TGStr_DeleteAccount_ConfirmationAlertDelete()
				  message:TGStr_DeleteAccount_ConfirmationAlertText()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_Delete(), nil];
	alert.tag = kDeclineConfirmAlertTag;
	[alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag != kDeclineConfirmAlertTag)
		return;
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	[self beginAccountDeletion];
}

- (void)beginAccountDeletion {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] passwordStateWithCompletion:^(TDPasswordState *state) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!state) {
			TGTermsOfServiceComplain(TGStr_DeleteAccount_CouldNotBeDeletedMessage());
			return;
		}
		if (state.hasPassword) {
			[strongSelf askAccountDeletionPassword];
			return;
		}
		[strongSelf deleteAccountWithPassword:@""];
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

- (void)deleteAccountWithPassword:(NSString *)password {
	[self deleteAccountWithPassword:password step:nil];
}

- (void)deleteAccountWithPassword:(NSString *)password step:(TGSecurityStepViewController *)step {
	[[TGClient shared] tdDeleteAccountWithReason:((@"Decline ToS update") ?: @"") password:(password ?: @"") completion:^(__unused TDOk *ok, TDError *error) {
		if (!error)
			return;
		if (step)
			[step refuseWithMessage:TGStr_TwoStepAuth_ThatPasswordIsWrong()];
		else
			TGTermsOfServiceComplain(TGStr_DeleteAccount_CouldNotBeDeletedMessage());
	}];
}

@end
