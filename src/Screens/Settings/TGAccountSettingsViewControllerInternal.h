#import <UIKit/UIKit.h>
#import "TDLib.h"
#import "TGAccountSettingsViewController.h"
#import "TGResendCountdown.h"

@class TGDatePickerSheet;

typedef NS_ENUM(NSInteger, TGAccountCodeButton) {
	TGAccountCodeButtonConfirm,
	TGAccountCodeButtonResend,
	TGAccountCodeButtonRetry,
	TGAccountCodeButtonMissingCode,
};

@interface TGAccountSettingsViewController () <TGAccountSettingsBridge, UIActionSheetDelegate, UIAlertViewDelegate>
@property (nonatomic, strong) TDUser *account;
@property (nonatomic, strong) NSString *phoneDetail;
@property (nonatomic, strong) TDUsernames *usernames;
@property (nonatomic, strong) NSString *publicLink;
@property (nonatomic, assign) NSInteger publicLinkExpiry;
@property (nonatomic, strong) NSArray<TDChatPhoto *> *photos;
@property (nonatomic, assign) BOOL photosLoaded;
@property (nonatomic, assign) BOOL photosFailed;
@property (nonatomic, strong) NSString *birthdayValue;
@property (nonatomic, strong) NSString *personalChatTitle;
@property (nonatomic, strong) NSString *colourDetail;
@property (nonatomic, strong) NSString *emojiStatusDetail;
@property (nonatomic, strong) NSArray *chatPicks;
@property (nonatomic, strong) id userProfileObserverToken;
@property (nonatomic, strong) TGResendCountdown *numberCodeResendCountdown;
@property (nonatomic, assign) NSInteger numberCodeResendSeconds;
@property (nonatomic, strong) NSString *numberCodeDescription;
@property (nonatomic, strong) NSString *numberCodeNextTitle;
@property (nonatomic, copy) NSArray *codeAlertButtonRoles;
@end

@interface TGAccountSettingsViewController (Loading)
- (void)reload;
- (void)reloadColour;
- (void)reloadEmojiStatus;
- (void)reloadAccountInfo;
- (void)reloadProfileFields;
- (void)reloadUsernames;
- (void)reloadPublicLink;
- (void)reloadPhotos;
@end

@interface TGAccountSettingsViewController (RowValueText)
- (NSString *)accountName;
- (NSString *)nameText;
- (NSString *)phoneText;
- (NSString *)usernameText;
- (NSString *)publicLinkText;
- (NSString *)photosText;
- (NSString *)birthdayText;
- (NSString *)personalChannelText;
- (NSString *)colourText;
- (NSString *)emojiStatusText;
@end

@interface TGAccountSettingsViewController (RowTaps)
- (void)nameTapped;
- (void)phoneTapped;
- (void)usernameTapped;
- (void)publicLinkTapped;
- (void)photosTapped;
- (void)birthdayTapped;
- (void)personalChannelTapped;
- (void)colourTapped;
- (void)emojiStatusTapped;
- (void)profileMusicTapped;
- (void)loginEmailTapped;
- (void)verifyEmailTapped;
- (void)pushUsernamesScreen;
@end

@interface TGAccountSettingsViewController (PersonalChannel)
- (void)showPersonalChatSheet;
- (void)showPersonalChatSheetWithPicks:(NSArray *)picks;
- (void)setPersonalChatFromPickAtIndex:(NSInteger)index;
@end

@interface TGAccountSettingsViewController (PhoneNumber)
- (void)beginChangeNumber;
- (void)stopNumberCodeCountdown;
- (void)beginNumberCodeCountdownWithSeconds:(NSInteger)seconds;
@end

@interface TGAccountSettingsViewController (AlertPrompts)
- (void)askForEmailWithTitle:(NSString *)title tag:(NSInteger)tag;
- (void)askForNewNumberPrefilled:(NSString *)prefill;
- (void)askForCodeWithTag:(NSInteger)tag description:(NSString *)description;
- (NSString *)numberCodeResendButtonTitle;
- (void)askForCodeWithTag:(NSInteger)tag description:(NSString *)description allowResend:(BOOL)allowResend;
- (TGAccountCodeButton)codeAlertButtonAtIndex:(NSInteger)buttonIndex;
- (void)reportResult:(BOOL)ok title:(NSString *)title
			 success:(NSString *)success
			 failure:(NSString *)failure;
- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex;
@end

@interface TGAccountSettingsViewController (TypedInput)
- (void)submitTypedName:(NSString *)typed;
- (void)submitTypedNumber:(NSString *)typed;
- (void)submitTypedNumberCode:(NSString *)typed
					fromAlert:(UIAlertView *)alertView
					  atIndex:(NSInteger)buttonIndex;
- (void)submitTypedEmail:(NSString *)typed login:(BOOL)login;
- (void)submitTypedEmailCode:(NSString *)typed
					   login:(BOOL)login
				   fromAlert:(UIAlertView *)alertView
					 atIndex:(NSInteger)buttonIndex;
@end

@interface TGAccountSettingsViewController (Birthday)
- (void)showBirthdayDatePickerSheet;
- (void)submitBirthdayFromPicker:(TGDatePickerSheet *)picker;
- (void)handleBirthdaySheetAtIndex:(NSInteger)index;
@end

@interface TGAccountSettingsViewController (ProfilePhoto)
- (void)handleProfilePhotoSheetAtIndex:(NSInteger)index;
- (void)handlePickedProfilePhotoInfo:(NSDictionary *)info asPublic:(BOOL)asPublic;
@end

@interface TGAccountSettingsViewController (ActionSheets)
- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index;
- (void)showSheet:(UIActionSheet *)sheet forRow:(NSString *)identifier;
@end
