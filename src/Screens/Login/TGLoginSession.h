#import <Foundation/Foundation.h>

// The login flow's step state, held apart from the view controller. Foundation
// only: no UIKit, no TDLib types, no localized strings, so the host tests can
// drive every decision in it. The controller reads and writes these values
// through its own accessors, and keeps the view work.

typedef NS_ENUM(NSInteger, TGLoginStep) {
	TGLoginStepPhone,
	TGLoginStepCode,
	TGLoginStepPassword,
	TGLoginStepEmail,
	TGLoginStepEmailCode,
	TGLoginStepRecoveryCode,
	TGLoginStepNewPassword,
	TGLoginStepNewPasswordConfirm,
	TGLoginStepNewPasswordHint,
	TGLoginStepRegistration
};

// What the code step expects to type: digits, a word, or a phrase.
typedef NS_ENUM(NSInteger, TGLoginCodeKind) {
	TGLoginCodeKindNumeric,
	TGLoginCodeKindWord,
	TGLoginCodeKindPhrase
};

extern const NSInteger TGLoginDefaultCodeLength;

// Where Forgot leads: the recovery code step, or the reset sheet when recovery
// cannot start.
typedef NS_ENUM(NSInteger, TGLoginForgotOutcome) {
	TGLoginForgotOutcomeRecovery,
	TGLoginForgotOutcomeResetOptions
};

// The email reset state TDLib reports while the email code step waits.
typedef NS_ENUM(NSInteger, TGLoginEmailResetState) {
	TGLoginEmailResetStatePending,
	TGLoginEmailResetStateAvailable,
	TGLoginEmailResetStateUnavailable
};

@interface TGLoginSession : NSObject

@property (nonatomic, assign) TGLoginStep currentStep;
@property (nonatomic, copy) NSString *savedPhoneNumber;
@property (nonatomic, copy) NSString *emailPattern;
@property (nonatomic, copy) NSString *passwordHint;
@property (nonatomic, copy) NSString *recoveryEmailPattern;
@property (nonatomic, copy) NSString *verifiedRecoveryCode;
@property (nonatomic, copy) NSString *pendingNewPassword;
@property (nonatomic, copy) NSString *nextCodeTypeTitle;
@property (nonatomic, assign) BOOL codeIsText;
@property (nonatomic, assign) BOOL codeIsPhrase;
@property (nonatomic, assign) NSInteger expectedCodeLength;
@property (nonatomic, assign) NSInteger resendSeconds;
@property (nonatomic, assign) NSInteger callRequestState;
@property (nonatomic, assign) BOOL suppressResendButton;
@property (nonatomic, copy) NSString *termsText;
@property (nonatomic, assign) NSInteger termsMinUserAge;
@property (nonatomic, copy) NSString *lastQueriedPhonePrefix;
@property (nonatomic, assign) BOOL countryCodeEdited;
@property (nonatomic, assign) BOOL didPrefillGuessedCountry;

// The kind of code a server asks for: a word or phrase code wins over digits.
+ (TGLoginCodeKind)codeKindForWord:(BOOL)isWord phrase:(BOOL)isPhrase;

// The length the code field takes: the reported length, or the default when
// the server reports none.
+ (NSInteger)codeLengthForReportedLength:(NSInteger)reported;

// The calling code table, keyed by ISO country id, values such as "+44".
+ (NSDictionary<NSString *, NSString *> *)dialCodes;

// The calling code ("+44") of a country id, or nil when the table has none.
+ (NSString *)dialCodeForCountryId:(NSString *)countryId;

// The first country whose calling code is the given one. A preferred country
// with that code wins over the others, so a phone in the user's own country
// names that country.
+ (NSString *)countryIdForDialCode:(NSString *)dialCode preferring:(NSString *)preferredId;

// The full number the server is asked for: "+" then the calling code digits,
// then the national digits.
+ (NSString *)fullPhoneForDialDigits:(NSString *)dialDigits nationalDigits:(NSString *)nationalDigits;

// The characters of the string that are ASCII digits, in order.
+ (NSString *)digitsOnly:(NSString *)string;

// The first `limit` digits of the string, in order.
+ (NSString *)digitsOnly:(NSString *)string limit:(NSUInteger)limit;

// Whether the trimmed input of a step may be submitted. The phone step needs
// at least four digits and a country code; a code is complete at the expected
// length (text codes at two characters); an email needs an @ and five
// characters. A step with no rule of its own needs some text.
+ (BOOL)hasSubmittableInput:(NSString *)text
                    forStep:(TGLoginStep)step
                 codeIsText:(BOOL)codeIsText
         expectedCodeLength:(NSInteger)expectedCodeLength
                countryCode:(NSString *)countryCode;

// Sets what the code step types. Numeric clears both text flags.
- (void)applyCodeKind:(TGLoginCodeKind)kind;

// Starts a resend countdown of the given length, and clears the call state.
- (void)beginCountdownForTimeout:(NSInteger)timeout;

- (BOOL)isCountingDown;

// Forgot's answer: the reset sheet when it failed, the recovery code step when it did not.
+ (TGLoginForgotOutcome)forgotOutcomeForError:(BOOL)failed;

// Whether a delete confirmation's answer deletes the account: only the alert
// that asked, and only its Delete button.
+ (BOOL)deletionConfirmedForAlertTag:(NSInteger)tag
						 buttonIndex:(NSInteger)buttonIndex
						   deleteTag:(NSInteger)deleteTag
					deleteButtonIndex:(NSInteger)deleteButtonIndex;

// Whether a failure's message reads as a flood wait: a retry time was given.
+ (BOOL)errorShowsFloodWaitForRetryAfterSeconds:(NSInteger)retryAfterSeconds;

// The step after a new-password step: password, then confirmation, then hint.
// Other steps are their own next step.
+ (TGLoginStep)newPasswordStepAfter:(TGLoginStep)step;

// Whether the typed confirmation is the pending password. An empty pending
// password never matches.
+ (BOOL)confirmationMatches:(NSString *)typed pendingPassword:(NSString *)pending;

// Whether a hint may be set: empty is allowed, and a hint may not be the password.
+ (BOOL)hintIsAllowed:(NSString *)hint forPassword:(NSString *)password;

// Whether the new password may be sent: both the recovery code and the password are needed.
+ (BOOL)canFinishNewPasswordWithRecoveryCode:(NSString *)code password:(NSString *)password;

// Whether an email pattern from TDLib means the address was accepted.
+ (BOOL)emailPatternAccepted:(NSString *)pattern;

// The message of the terms alert, or nil when no alert is shown. The alert
// shows the terms text, then the minimum-age line after a blank line. The
// age line is nil when the terms set no minimum age.
+ (NSString *)termsPopupMessageWhenShown:(BOOL)shown text:(NSString *)text minAgeLine:(NSString *)minAgeLine;

// A registration name as it is sent: surrounding whitespace removed, an empty string when none was typed.
+ (NSString *)trimmedRegistrationName:(NSString *)typed;

// Applies the email reset state to the resend item. Returns YES when a countdown
// of resetIn seconds should run.
- (BOOL)applyEmailResetState:(TGLoginEmailResetState)state resetIn:(NSInteger)resetIn;

@end
