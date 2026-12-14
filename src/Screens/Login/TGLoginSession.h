#import <Foundation/Foundation.h>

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

+ (TGLoginCodeKind)codeKindForWord:(BOOL)isWord phrase:(BOOL)isPhrase;

+ (NSInteger)codeLengthForReportedLength:(NSInteger)reported;

+ (NSDictionary<NSString *, NSString *> *)dialCodes;

+ (NSString *)dialCodeForCountryId:(NSString *)countryId;

+ (NSString *)countryIdForDialCode:(NSString *)dialCode preferring:(NSString *)preferredId;

+ (NSString *)fullPhoneForDialDigits:(NSString *)dialDigits nationalDigits:(NSString *)nationalDigits;

+ (NSString *)digitsOnly:(NSString *)string;

+ (NSString *)digitsOnly:(NSString *)string limit:(NSUInteger)limit;

+ (BOOL)hasSubmittableInput:(NSString *)text
                    forStep:(TGLoginStep)step
                 codeIsText:(BOOL)codeIsText
         expectedCodeLength:(NSInteger)expectedCodeLength
                countryCode:(NSString *)countryCode;

- (void)applyCodeKind:(TGLoginCodeKind)kind;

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

// Applies the email reset state to the resend item. Returns YES when a countdown
// of resetIn seconds should run.
- (BOOL)applyEmailResetState:(TGLoginEmailResetState)state resetIn:(NSInteger)resetIn;

@end
