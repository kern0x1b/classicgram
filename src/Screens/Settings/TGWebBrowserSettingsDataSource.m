#import "TGWebBrowserSettingsDataSource.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGClient+AppSettings.h"
#import "TGLocalization.h"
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
	return [[TGClient shared] cachedWebBrowserSettings][@"inAppExceptions"] ?: @[];
}

- (NSArray *)externalExceptions {
	return [[TGClient shared] cachedWebBrowserSettings][@"externalExceptions"] ?: @[];
}

- (BOOL)opensLinksExternally {
	return [[[TGClient shared] cachedWebBrowserSettings][@"openExternalBrowser"] boolValue];
}

- (void)setOpensLinksExternally:(BOOL)requested {
	BOOL closeButton = [[[TGClient shared] cachedWebBrowserSettings][@"displayCloseButton"] boolValue];
	[[TGClient shared] changeWebBrowserSettingsOpenExternal:requested
										 displayCloseButton:closeButton
												 completion:^(BOOL success) {
		if (success)
			return;
		[self redraw];
		TGPrivacyComplain(TGL(@"Privacy.TheSettingCouldNotBeChanged", @"That setting could not be changed."));
	}];
}

- (NSString *)inAppHeader {
	return TGSectionHeaderTitle(TGL(@"WebBrowser.Exceptions.OpenInApp", @"OPEN IN-APP"),
		(NSInteger)self.inAppExceptions.count);
}

- (NSString *)inAppFooter {
	if (!self.inAppExceptions.count)
		return nil;
	return TGL(@"WebBrowser.Exceptions.InAppInfo", @"These sites will still be opened in-app.");
}

- (NSArray *)inAppRows {
	__weak typeof(self) weakSelf = self;
	return TGWebBrowserExceptionRows(self.inAppExceptions, @"exception.in_app", ^(NSString *url) {
		[weakSelf removeException:url];
	});
}

- (NSString *)externalHeader {
	return TGSectionHeaderTitle(TGL(@"WebBrowser.Exceptions.DontOpenInApp", @"DON'T OPEN IN-APP"),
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
	[[TGClient shared] removeWebBrowserSettingsExceptionForUrl:url completion:^(BOOL success) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!success)
			TGPrivacyComplain(TGL(@"Privacy.TheSettingCouldNotBeChanged", @"That setting could not be changed."));
		[strongSelf redraw];
	}];
}

- (void)addException {
	TGAlertView *ask = [TGAlertView alloc];
	ask = [ask initWithTitle:TGL(@"WebBrowser.Exceptions.AddException", @"Add an Exception...")
					 message:TGL(@"WebBrowser.Exceptions.Create.Placeholder", @"Website address")
					delegate:self
		   cancelButtonTitle:TGL(@"Common.Cancel", @"Cancel")
		   otherButtonTitles:TGL(@"Common.Next", @"Next"), nil];
	if ([ask respondsToSelector:@selector(setAlertViewStyle:)])
		ask.alertViewStyle = UIAlertViewStylePlainTextInput;
	ask.tag = kTGWebBrowserAddExceptionAlertTag;
	[ask show];
}

- (void)deleteAllExceptions {
	TGAlertView *confirm = [TGAlertView alloc];
	confirm = [confirm initWithTitle:TGL(@"WebBrowser.Exceptions.DeleteAll", @"Delete All Exceptions")
							 message:nil
							delegate:self
				   cancelButtonTitle:TGL(@"Common.Cancel", @"Cancel")
				   otherButtonTitles:TGL(@"Common.Delete", @"Delete"), nil];
	confirm.tag = kTGWebBrowserDeleteAllExceptionsAlertTag;
	[confirm show];
}

- (void)alertView:(UIAlertView *)alertView didDismissWithButtonIndex:(NSInteger)buttonIndex {
	if (alertView.tag == kTGWebBrowserDeleteAllExceptionsAlertTag) {
		if (buttonIndex == alertView.cancelButtonIndex)
			return;
		__weak typeof(self) weakSelf = self;
		[[TGClient shared] removeAllWebBrowserSettingsExceptionsWithCompletion:^(BOOL success) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (!success)
				TGPrivacyComplain(TGL(@"Privacy.TheSettingCouldNotBeChanged", @"That setting could not be changed."));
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
		[[TGActionSheetAction alloc] initWithTitle:TGL(@"WebBrowser.Exception.OpenInBrowser", @"Always Open Externally") action:@"external"],
		[[TGActionSheetAction alloc] initWithTitle:TGL(@"WebBrowser.Exception.OpenInApp", @"Always Open In-App") action:@"inApp"],
		[[TGActionSheetAction alloc] initWithTitle:TGL(@"Common.Cancel", @"Cancel") action:@"cancel" type:TGActionSheetActionTypeCancel],
	];
	__weak typeof(self) weakSelf = self;
	void (^chosen)(id, NSString *) = ^(id target, NSString *action) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || [action isEqualToString:@"cancel"])
			return;
		NSString *url = strongSelf.pendingExceptionUrl;
		strongSelf.pendingExceptionUrl = nil;
		[[TGClient shared] addWebBrowserSettingsExceptionForUrl:url
								   openExternally:[action isEqualToString:@"external"]
									   completion:^(BOOL success) {
			__strong typeof(weakSelf) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (!success)
				TGPrivacyComplain(TGL(@"Privacy.TheSettingCouldNotBeChanged", @"That setting could not be changed."));
			[innerSelf redraw];
		}];
	};
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil actions:actions actionBlock:chosen target:self];
	UIView *view = self.controller.view;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(view.bounds), CGRectGetMidY(view.bounds), 1, 1)
					inView:view];
}

- (void)redraw {
	[self.controller reloadWithScreen:TGWebBrowserSettingsScreenBuild(self)];
}

@end
