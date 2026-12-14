#import "TGBotVerificationDataSource.h"
#import "TGSettingsErrorAlert.h"
#import "TGBotVerificationContent.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGAlertView.h"
#import "TGFriendlyError.h"
#import "TGBotDerivation.h"
#import "TGBotService.h"
#import "TGComplaintAlert.h"
#import "TGContactsService.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGTableScreenController.h"
#import "TGUserDisplayNameStore.h"

@interface TGBotVerificationDataSource ()
@property (nonatomic, assign) int64_t botUserId;
@property (nonatomic, copy) NSString *botName;
@property (nonatomic, assign) BOOL checked;
@property (nonatomic, strong) TDBotVerificationParameters *parameters;
@end

@implementation TGBotVerificationDataSource

- (NSString *)botNameText {
	return self.botName.length ? self.botName : TGStr_GroupInfo_SharedMediaNone();
}

- (NSString *)organizationName {
	return self.parameters.organizationName;
}

- (NSString *)emptyText {
	return @"";
}

- (BOOL)isChecked {
	return self.botUserId != 0 && self.checked;
}

- (TGBotVerificationContent *)content {
	TGBotVerificationContent *content = [[TGBotVerificationContent alloc] init];
	content.botNameText = self.botNameText;
	content.organizationName = self.organizationName;
	content.emptyText = self.emptyText;
	content.isChecked = self.isChecked;
	return content;
}

- (TGAlertView *)alertWithTitle:(NSString *)title message:(NSString *)message okTitle:(NSString *)okTitle plainText:(BOOL)plainText text:(NSString *)text placeholder:(NSString *)placeholder completion:(void (^)(BOOL ok, NSString *value))completion {
	__weak TGAlertView *weakAlert = nil;
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:title message:message cancelButtonTitle:TGStr_Common_Cancel() okButtonTitle:okTitle completionBlock:^(bool okButtonPressed) {
		completion(okButtonPressed, [weakAlert textFieldAtIndex:0].text);
	}];
	weakAlert = alert;
	if (plainText) {
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
		[alert textFieldAtIndex:0].text = text;
		[alert textFieldAtIndex:0].placeholder = placeholder;
	}
	return alert;
}

- (void)askForBotUsername {
	__weak typeof(self) weakSelf = self;
	TGAlertView *alert = [self alertWithTitle:TGStr_ChatbotSetup_BotSearchPlaceholder() message:nil okTitle:TGStr_Common_Done() plainText:YES text:self.botName placeholder:TGStr_ChatbotSetup_BotSearchPlaceholder() completion:^(BOOL ok, NSString *value) {
		TGBotVerificationDataSource *strongSelf = weakSelf;
		if (ok && value.length)
			[strongSelf resolveBotUsername:value];
	}];
	[alert show];
}

- (void)resolveBotUsername:(NSString *)username {
	__weak typeof(self) weakSelf = self;
	[TGContactsService userIdForUsername:username completion:^(int64_t userId, TDError *error) {
		TGBotVerificationDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			TGPrivacyComplain(TGStr_ChatbotSetup_BotLookupFailed());
			return;
		}
		if (!userId) {
			TGPrivacyComplain(TGStr_ChatbotSetup_BotNotFoundStatus());
			return;
		}
		strongSelf.botUserId = userId;
		strongSelf.botName = [TGUserDisplayNameStore nameForUserId:userId];
		strongSelf.checked = NO;
		strongSelf.parameters = nil;
		[strongSelf.controller refreshScreen];
		[TGBotService verificationParametersForBotUserId:userId completion:^(TDBotVerificationParameters *parameters, TDError *error) {
			TGBotVerificationDataSource *innerSelf = weakSelf;
			if (!innerSelf || innerSelf.botUserId != userId)
				return;
			if (error || !parameters || !parameters.organizationName.length) {
				innerSelf.botUserId = 0;
				innerSelf.botName = nil;
				innerSelf.checked = NO;
				innerSelf.parameters = nil;
				[innerSelf.controller refreshScreen];
				TGPrivacyComplain(error ? TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) : TGStr_BotVerification_Resolve_ErrorNotVerifier());
				return;
			}
			innerSelf.checked = YES;
			innerSelf.parameters = parameters;
			[innerSelf.controller refreshScreen];
		}];
	}];
}

- (void)askForGrantTarget {
	__weak typeof(self) weakSelf = self;
	TGAlertView *alert = [self alertWithTitle:TGStr_BotVerification_ChooseChat() message:nil okTitle:TGStr_Common_Next() plainText:YES text:nil placeholder:TGStr_Profile_Username() completion:^(BOOL ok, NSString *value) {
		TGBotVerificationDataSource *strongSelf = weakSelf;
		if (ok && value.length)
			[strongSelf resolveGrantTargetForUsername:value];
	}];
	[alert show];
}

- (void)resolveGrantTargetForUsername:(NSString *)username {
	__weak typeof(self) weakSelf = self;
	[TGBotService resolveBotVerificationTargetForUsername:username completion:^(TDChat *chat, TDError *error) {
		TGBotVerificationDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		int64_t targetId = TGBotVerificationTargetId(chat);
		if (error || !targetId) {
			TGPrivacyComplain(TGStr_BotVerification_Resolve_ErrorNotFound());
			return;
		}
		BOOL isChat = TGBotVerificationTargetIsChat(chat);
		NSString *name = chat.title.length ? chat.title : username;
		TGAlertView *ask = [strongSelf alertWithTitle:TGStr_BotVerification_Verify_Verify() message:TGStr_BotVerification_Verify_Confirm_Text(name) okTitle:TGStr_BotVerification_Verify_Verify() plainText:YES text:strongSelf.parameters.defaultCustomDescription.text placeholder:nil completion:^(BOOL ok, NSString *description) {
			if (ok)
				[weakSelf grantTargetId:targetId isChat:isChat name:name description:description];
		}];
		[ask show];
	}];
}

- (void)grantTargetId:(int64_t)targetId isChat:(BOOL)isChat name:(NSString *)name description:(NSString *)description {
	__weak typeof(self) weakSelf = self;
	[TGBotService grantBotVerification:self.botUserId toTargetId:targetId targetIsChat:isChat customDescription:description completion:^(TDError *error) {
		TGBotVerificationDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			TGSettingsShowErrorAlert(TGStr_Settings_Error_BotVerificationAddTitle(), TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()));
			return;
		}
		[TGSnackbar showInView:strongSelf.controller.view text:TGStr_BotVerification_Added(name) seconds:2 onCommit:nil];
	}];
}

- (void)askForRevokeTarget {
	__weak typeof(self) weakSelf = self;
	TGAlertView *alert = [self alertWithTitle:TGStr_BotVerification_ChooseChat() message:nil okTitle:TGStr_BotVerification_Remove_Remove() plainText:YES text:nil placeholder:TGStr_Profile_Username() completion:^(BOOL ok, NSString *value) {
		TGBotVerificationDataSource *strongSelf = weakSelf;
		if (ok && value.length)
			[strongSelf resolveRevokeTargetForUsername:value];
	}];
	[alert show];
}

- (void)resolveRevokeTargetForUsername:(NSString *)username {
	__weak typeof(self) weakSelf = self;
	[TGBotService resolveBotVerificationTargetForUsername:username completion:^(TDChat *chat, TDError *error) {
		TGBotVerificationDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		int64_t targetId = TGBotVerificationTargetId(chat);
		if (error || !targetId) {
			TGPrivacyComplain(TGStr_BotVerification_Resolve_ErrorNotFound());
			return;
		}
		BOOL isChat = TGBotVerificationTargetIsChat(chat);
		NSString *name = chat.title.length ? chat.title : username;
		TGAlertView *confirm = [strongSelf alertWithTitle:TGStr_BotVerification_Remove_Remove() message:TGStr_BotVerification_Remove_Confirm_Text(name) okTitle:TGStr_BotVerification_Remove_Remove() plainText:NO text:nil placeholder:nil completion:^(BOOL ok, NSString *value) {
			if (ok)
				[weakSelf revokeTargetId:targetId isChat:isChat name:name];
		}];
		[confirm show];
	}];
}

- (void)revokeTargetId:(int64_t)targetId isChat:(BOOL)isChat name:(NSString *)name {
	__weak typeof(self) weakSelf = self;
	[TGBotService revokeBotVerification:self.botUserId fromTargetId:targetId targetIsChat:isChat completion:^(TDError *error) {
		TGBotVerificationDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			TGSettingsShowErrorAlert(TGStr_Settings_Error_BotVerificationRemoveTitle(), TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()));
			return;
		}
		[TGSnackbar showInView:strongSelf.controller.view text:TGStr_BotVerification_Removed(name) seconds:2 onCommit:nil];
	}];
}

@end
