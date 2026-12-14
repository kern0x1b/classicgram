#import "TGWebBrowserSettingsViewController.h"
#import "TGWebBrowserSettingsListBridge.h"
#import "TGWebBrowserSettingsModels.h"
#import "TGWebBrowserExceptionRows.h"
#import "TGWebBrowserExceptionURL.h"
#import "TGNotificationCatalog.h"
#import "TGClient+AppSettings.h"
#import "TGSettingsService.h"
#import "TDError.h"
#import "TDWebBrowserSettings.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TGSectionHeaderTitle.h"

static const NSInteger kTGWebBrowserAddExceptionAlertTag = 1;
static const NSInteger kTGWebBrowserDeleteAllExceptionsAlertTag = 2;

@interface TGWebBrowserSettingsViewController () <TGWebBrowserSettingsListHandler, UIAlertViewDelegate>

@property (nonatomic, strong) TGWebBrowserSettingsListBridge *list;
@property (nonatomic, copy) NSString *pendingExceptionUrl;

- (void)reloadScreen;
- (NSArray *)inAppExceptions;
- (NSArray *)externalExceptions;
- (void)removeException:(NSString *)url;

@end

@implementation TGWebBrowserSettingsViewController

- (instancetype)init {
	TGWebBrowserSettingsListBridge *list = [[TGWebBrowserSettingsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	__weak typeof(self) weakSelf = self;
	self.settingsChangedObserverToken = [TGWebBrowserSettingsDidChange observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf reloadScreen];
	}];
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (self.settingsChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.settingsChangedObserverToken];
}

- (void)reloadScreen {
	__weak typeof(self) weakSelf = self;
	[self.list loadWithCompletion:^(NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf refreshScreen];
	}];
}

- (NSArray *)inAppExceptions {
	return [TGSettingsService cachedWebBrowserSettings].inAppExceptions;
}

- (NSArray *)externalExceptions {
	return [TGSettingsService cachedWebBrowserSettings].externalExceptions;
}

- (void)loadModelsWithCompletion:(void (^)(TGWebBrowserSettingsModels *container, NSError *error))completion {
	TGWebBrowserSettingsModels *container = [[TGWebBrowserSettingsModels alloc] init];
	container.inAppRows = [self inAppExceptions];
	container.externalRows = [self externalExceptions];
	completion(container, nil);
}

- (void)removeInAppRowsModel:(TDWebDomainException *)model {
	[self removeException:TGWebBrowserExceptionRemovalURL(model)];
}

- (void)removeExternalRowsModel:(TDWebDomainException *)model {
	[self removeException:TGWebBrowserExceptionRemovalURL(model)];
}

- (BOOL)opensLinksExternally {
	return [TGSettingsService cachedWebBrowserSettings].openExternalBrowser;
}

- (void)setOpensLinksExternally:(BOOL)value completion:(void (^)(BOOL success))completion {
	BOOL closeButton = [TGSettingsService cachedWebBrowserSettings].displayCloseButton;
	[TGSettingsService changeWebBrowserSettingsOpenExternal:value
										displayCloseButton:closeButton
												completion:^(TDError *error) {
													if (completion)
														completion(!error);
												}];
}

- (NSString *)inAppHeader {
	return TGSectionHeaderTitle(TGStr_WebBrowser_Exceptions_OpenInApp(), (NSInteger)self.inAppExceptions.count);
}

- (NSString *)inAppFooter {
	if (!self.inAppExceptions.count)
		return nil;
	return TGStr_WebBrowser_Exceptions_InAppInfo();
}

- (NSString *)externalHeader {
	return TGSectionHeaderTitle(TGStr_WebBrowser_Exceptions_DontOpenInApp(), (NSInteger)self.externalExceptions.count);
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
		[strongSelf reloadScreen];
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
			[strongSelf reloadScreen];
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
			[innerSelf reloadScreen];
		}];
	};
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil actions:actions actionBlock:chosen target:self];
	UIView *view = self.view;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(view.bounds), CGRectGetMidY(view.bounds), 1, 1)
					inView:view];
}

@end
