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

@end
