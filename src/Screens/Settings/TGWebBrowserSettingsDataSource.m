#import "TGWebBrowserSettingsDataSource.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGClient+AppSettings.h"
#import "TGSettingsService.h"
#import "TDError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TGSectionHeaderTitle.h"
#import "TGTableScreenController.h"
#import "TGWebBrowserExceptionRows.h"
#import "TGWebBrowserExceptionURL.h"

static const NSInteger kTGWebBrowserAddExceptionAlertTag = 1;
static const NSInteger kTGWebBrowserDeleteAllExceptionsAlertTag = 2;

@interface TGWebBrowserSettingsDataSource () <UIAlertViewDelegate>
@property (nonatomic, copy) NSString *pendingExceptionUrl;
@end

@implementation TGWebBrowserSettingsDataSource

- (NSArray *)inAppExceptions {
	return [[TGClient shared] cachedWebBrowserSettings][@"inAppExceptions"];
}

- (NSArray *)externalExceptions {
	return [[TGClient shared] cachedWebBrowserSettings][@"externalExceptions"];
}

- (BOOL)opensLinksExternally {
	return [[[TGClient shared] cachedWebBrowserSettings][@"openExternalBrowser"] boolValue];
}

- (void)setOpensLinksExternally:(BOOL)requested completion:(void (^)(BOOL success))completion {
	BOOL closeButton = [[[TGClient shared] cachedWebBrowserSettings][@"displayCloseButton"] boolValue];
	[TGSettingsService changeWebBrowserSettingsOpenExternal:requested
										 displayCloseButton:closeButton
												 completion:^(TDError *error) {
													 if (completion)
														 completion(!error);
												 }];
}

- (NSString *)inAppHeader {
	return TGSectionHeaderTitle(TGStr_WebBrowser_Exceptions_OpenInApp(),
		(NSInteger)self.inAppExceptions.count);
}

- (NSString *)inAppFooter {
	if (!self.inAppExceptions.count)
		return nil;
	return TGStr_WebBrowser_Exceptions_InAppInfo();
}

- (NSArray *)inAppRows {
	__weak typeof(self) weakSelf = self;
	return TGWebBrowserExceptionRows(self.inAppExceptions, @"exception.in_app", ^(NSString *url) {
		[weakSelf removeException:url];
	});
}

- (NSString *)externalHeader {
	return TGSectionHeaderTitle(TGStr_WebBrowser_Exceptions_DontOpenInApp(),
		(NSInteger)self.externalExceptions.count);
}

- (NSArray *)externalRows {
	__weak typeof(self) weakSelf = self;
	return TGWebBrowserExceptionRows(self.externalExceptions, @"exception.external", ^(NSString *url) {
		[weakSelf removeException:url];
	});
}

- (BOOL)hasExceptions {
	return self.inAppExceptions.count + self.externalExceptions.count > 0;
}

- (void)removeException:(NSString *)url {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService removeWebBrowserSettingsExceptionForUrl:url completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error)
			TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
		[strongSelf redraw];
	}];
}

- (void)addException {
	TGAlertView *ask = [TGAlertView alloc];
	ask = [ask initWithTitle:TGStr_WebBrowser_Exceptions_AddException()
					 message:TGStr_WebBrowser_Exceptions_Create_Placeholder()
					delegate:self
		   cancelButtonTitle:TGStr_Common_Cancel()
		   otherButtonTitles:TGStr_Common_Next(), nil];
	if ([ask respondsToSelector:@selector(setAlertViewStyle:)])
		ask.alertViewStyle = UIAlertViewStylePlainTextInput;
	ask.tag = kTGWebBrowserAddExceptionAlertTag;
	[ask show];
}

- (void)deleteAllExceptions {
	TGAlertView *confirm = [TGAlertView alloc];
	confirm = [confirm initWithTitle:TGStr_WebBrowser_Exceptions_DeleteAll()
							 message:nil
							delegate:self
				   cancelButtonTitle:TGStr_Common_Cancel()
				   otherButtonTitles:TGStr_Common_Delete(), nil];
	confirm.tag = kTGWebBrowserDeleteAllExceptionsAlertTag;
	[confirm show];
}

- (void)alertView:(UIAlertView *)alertView didDismissWithButtonIndex:(NSInteger)buttonIndex {
	if (alertView.tag == kTGWebBrowserDeleteAllExceptionsAlertTag) {
		if (buttonIndex == alertView.cancelButtonIndex)
			return;
		__weak typeof(self) weakSelf = self;
		[TGSettingsService removeAllWebBrowserSettingsExceptionsWithCompletion:^(TDError *error) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error)
				TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
			[strongSelf redraw];
		}];
		return;
	}

	if (alertView.tag != kTGWebBrowserAddExceptionAlertTag || buttonIndex == alertView.cancelButtonIndex)
		return;
	NSString *entered = [alertView textFieldAtIndex:0].text;
	entered = TGWebBrowserNormalizeExceptionURL(entered);
	if (!entered.length)
		return;
	self.pendingExceptionUrl = entered;

	NSArray *actions = @[
		[[TGActionSheetAction alloc] initWithTitle:TGStr_WebBrowser_Exception_OpenInBrowser() action:@"external"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_WebBrowser_Exception_OpenInApp() action:@"inApp"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel" type:TGActionSheetActionTypeCancel],
	];
	__weak typeof(self) weakSelf = self;
	void (^chosen)(id, NSString *) = ^(id target, NSString *action) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || [action isEqualToString:@"cancel"])
			return;
		NSString *url = strongSelf.pendingExceptionUrl;
		strongSelf.pendingExceptionUrl = nil;
		[TGSettingsService addWebBrowserSettingsExceptionForUrl:url
								   openExternally:[action isEqualToString:@"external"]
									   completion:^(TDError *error) {
			__strong typeof(weakSelf) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (error)
				TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
			[innerSelf redraw];
		}];
	};
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil actions:actions actionBlock:chosen target:self];
	UIView *view = self.controller.view;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(view.bounds), CGRectGetMidY(view.bounds), 1, 1)
					inView:view];
}

- (void)redraw {
	[self.controller refreshScreen];
}

@end
