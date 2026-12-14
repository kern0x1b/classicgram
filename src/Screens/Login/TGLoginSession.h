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

typedef NS_ENUM(NSInteger, TGLoginForgotOutcome) {
	TGLoginForgotOutcomeRecovery,
	TGLoginForgotOutcomeResetOptions
};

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

+ (TGLoginForgotOutcome)forgotOutcomeForError:(BOOL)failed;

+ (BOOL)deletionConfirmedForAlertTag:(NSInteger)tag
						 buttonIndex:(NSInteger)buttonIndex
						   deleteTag:(NSInteger)deleteTag
					deleteButtonIndex:(NSInteger)deleteButtonIndex;

+ (BOOL)errorShowsFloodWaitForRetryAfterSeconds:(NSInteger)retryAfterSeconds;

+ (TGLoginStep)newPasswordStepAfter:(TGLoginStep)step;

+ (BOOL)confirmationMatches:(NSString *)typed pendingPassword:(NSString *)pending;

+ (BOOL)hintIsAllowed:(NSString *)hint forPassword:(NSString *)password;

+ (BOOL)canFinishNewPasswordWithRecoveryCode:(NSString *)code password:(NSString *)password;

+ (BOOL)emailPatternAccepted:(NSString *)pattern;

+ (NSString *)termsPopupMessageWhenShown:(BOOL)shown text:(NSString *)text minAgeLine:(NSString *)minAgeLine;

+ (NSString *)trimmedRegistrationName:(NSString *)typed;

- (BOOL)applyEmailResetState:(TGLoginEmailResetState)state resetIn:(NSInteger)resetIn;

@end
