#import "TGSessionsDataSource.h"
#import "TGTableScreenController.h"
#import "TGTableRow.h"
#import "TGActionSheet.h"
#import "TGQRViewController.h"
#import "TGSnackbar.h"
#import "TGAlertView.h"
#import "TGLoginLinkRecognition.h"
#import "TGClient+Privacy.h"
#import "TGClient+Account.h"
#import "TGDateUtils.h"
#import "TGStrings.h"
#import "TGTheme.h"

@interface TGSessionsDataSource ()

@property (nonatomic, strong) NSArray *sessions;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL refreshing;
@property (nonatomic, assign) NSInteger ttlDays;
@property (nonatomic, weak) TGQRViewController *scanner;
@property (nonatomic, weak) UIView *loginToastView;
@property (nonatomic, assign) long long loginToastSessionId;
@property (nonatomic, strong) id unconfirmedSessionObserver;

@end

@implementation TGSessionsDataSource

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
	if (self.unconfirmedSessionObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.unconfirmedSessionObserver];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	self.unconfirmedSessionObserver = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGUnconfirmedSessionDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
					[weakSelf refresh];
				}];
	[self refresh];
}

- (void)appear {
	if (self.loaded)
		[self refresh];
}

- (void)disappear {
	if (self.currentActionSheet) {
		NSInteger cancelIndex = self.currentActionSheet.cancelButtonIndex;
		[self.currentActionSheet dismissWithClickedButtonIndex:cancelIndex animated:NO];
		self.currentActionSheet = nil;
	}
	[self dismissLoginToastAnimated:NO];
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(refresh)
											   object:nil];
}

- (void)refresh {
	if (self.refreshing)
		return;
	self.refreshing = YES;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] activeSessionsWithCompletion:^(NSArray *sessions, NSInteger inactiveTtlDays) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.refreshing = NO;
		strongSelf.loaded = YES;
		strongSelf.ttlDays = inactiveTtlDays;
		strongSelf.sessions = sessions ?: [NSArray array];
		[strongSelf.controller refreshScreen];
	}];
}

- (NSString *)stringIn:(NSDictionary *)session forKey:(NSString *)key {
	id value = session[key];
	if (![value isKindOfClass:[NSString class]])
		return @"";
	return [value stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceCharacterSet]];
}

- (NSString *)titleForSession:(NSDictionary *)session {
	NSString *app = [self stringIn:session forKey:@"appName"];
	if (!app.length)
		app = [self stringIn:session forKey:@"name"];
	if (!app.length)
		app = TGStr_AuthSessions_UnknownApplication();
	NSString *version = [self stringIn:session forKey:@"appVersion"];
	if (version.length)
		return [NSString stringWithFormat:@"%@ %@", app, version];
	return app;
}

- (NSString *)subtitleForSession:(NSDictionary *)session {
	NSString *device = [self stringIn:session forKey:@"deviceModel"];
	NSString *platform = [self stringIn:session forKey:@"platform"];
	NSString *ip = [self stringIn:session forKey:@"ip"];
	NSString *location = [self stringIn:session forKey:@"location"];

	NSMutableArray *first = [NSMutableArray array];
	if (device.length)
		[first addObject:device];
	if (platform.length)
		[first addObject:platform];

	NSMutableArray *second = [NSMutableArray array];
	if (ip.length)
		[second addObject:ip];
	if (location.length)
		[second addObject:location];

	if ([session[@"isCurrent"] boolValue]) {
		[second addObject:TGStr_Presence_online()];
	} else if ([session[@"isUnconfirmed"] boolValue]) {
		[second addObject:TGStr_AuthSessions_NotConfirmedBadge()];
	} else {
		NSString *seen = [self lastActiveTextForSession:session];
		if (seen.length)
			[second addObject:seen];
	}

	NSMutableArray *lines = [NSMutableArray array];
	if (first.count)
		[lines addObject:[first componentsJoinedByString:@", "]];
	if (second.count)
		[lines addObject:[second componentsJoinedByString:@" - "]];
	return [lines componentsJoinedByString:@"\n"];
}

- (NSString *)lastActiveTextForSession:(NSDictionary *)session {
	long long stamp = [session[@"lastActive"] longLongValue];
	if (stamp <= 0)
		return nil;

	NSDate *date = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)stamp];
	NSTimeInterval age = -[date timeIntervalSinceNow];
	if (age < 0)
		age = 0;

	if (age < 60)
		return TGStr_Time_JustNow();

	if (age < 60 * 60 * 12)
		return [TGDateUtils stringForShortTime:(int)stamp];
	return [TGDateUtils stringForShortDate:(int)stamp];
}

- (NSArray *)othersOnly {
	NSMutableArray *others = [NSMutableArray array];
	for (NSDictionary *session in self.sessions)
		if (![session[@"isCurrent"] boolValue])
			[others addObject:session];
	return others;
}

- (NSDictionary *)currentSession {
	for (NSDictionary *session in self.sessions)
		if ([session[@"isCurrent"] boolValue])
			return session;
	return nil;
}

- (NSArray *)ttlOptions {
	return [NSArray arrayWithObjects:
			[NSNumber numberWithInteger:7],
		[NSNumber numberWithInteger:30],
		[NSNumber numberWithInteger:90],
		[NSNumber numberWithInteger:180], nil];
}

- (NSString *)ttlTitleForDays:(NSInteger)days {
	if (days <= 0)
		return TGStr_AuthSessions_TerminateIfAwayNever();
	if (days <= 7)
		return TGStr_AuthSessions_TerminateIfAwayOneWeek();
	if (days <= 30)
		return TGStr_AuthSessions_TerminateIfAwayOneMonth();
	if (days <= 90)
		return TGStr_AuthSessions_TerminateIfAwayThreeMonths();
	return TGStr_AuthSessions_TerminateIfAwaySixMonths();
}

- (UIView *)sheetHostView {
	UIViewController *controller = self.controller;
	if (controller.navigationController.view)
		return controller.navigationController.view;
	return controller.view;
}

- (void)refreshScreenIfAttached {
	[self.controller refreshScreen];
}

#pragma mark - screen source

- (BOOL)hasCurrent {
	return [self currentSession] != nil;
}

- (BOOL)hasOthers {
	return [self othersOnly].count > 0;
}

- (BOOL)isLoading {
	return !self.loaded;
}

- (BOOL)isLoaded {
	return self.loaded;
}

- (NSString *)othersTitle {
	return [self hasOthers] ? TGStr_AuthSessions_OtherSessions() : nil;
}

- (NSString *)ttlTitle {
	return [self ttlTitleForDays:self.ttlDays];
}

- (NSArray *)currentRows {
	NSDictionary *session = [self currentSession];
	if (!session)
		return [NSArray array];
	return [NSArray arrayWithObject:[self rowForSession:session action:nil]];
}

- (NSArray *)otherRows {
	NSMutableArray *rows = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	for (NSDictionary *session in [self othersOnly]) {
		[rows addObject:[self rowForSession:session action:^{
			[weakSelf openSession:session];
		}]];
	}
	return rows;
}

- (TGTableRow *)rowForSession:(NSDictionary *)session action:(dispatch_block_t)action {
	TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"session.%lld", [session[@"id"] longLongValue]]
													  title:[self titleForSession:session]
												   subtitle:[self subtitleForSession:session]
													 action:action];
	row = [row styledWithTitleStyle:TGTableTextStyleBold17
						detailStyle:TGTableTextStyleDefault
						detailLines:2
						  disclosed:action != nil];
	return [row withDetailTone:[session[@"isUnconfirmed"] boolValue] ? TGTableRowToneDestructive : TGTableRowToneDisabled];
}

- (void)openSession:(NSDictionary *)session {
	if (![session[@"id"] longLongValue])
		return;
	TGSessionDetailViewController *detail = [[TGSessionDetailViewController alloc] initWithSession:session];
	detail.detailDelegate = self;
	[self.controller.navigationController pushViewController:detail animated:YES];
}

- (void)terminateRowAt:(NSInteger)index {
	NSArray *others = [self othersOnly];
	if (index < 0 || index >= (NSInteger)others.count)
		return;
	[self terminateSessions:[NSArray arrayWithObject:others[(NSUInteger)index]]];
}

- (void)terminateSessions:(NSArray *)targets {
	if (!targets.count)
		return;

	NSMutableArray *validTargets = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	for (NSDictionary *session in targets) {
		long long sessionId = [session[@"id"] longLongValue];
		if (!sessionId)
			continue;
		[validTargets addObject:session];
		[[TGClient shared] terminateSession:sessionId completion:^(BOOL ok) {
			TGSessionsDataSource *strongSelf = weakSelf;
			if (!ok) {
				[strongSelf refresh];
				if (strongSelf)
					[TGSnackbar showInView:[strongSelf sheetHostView]
									  text:TGStr_AuthSessions_TerminateSessionFailed()
								   seconds:2
								  onCommit:nil];
			}
		}];
	}
	[self removeSessionsFromListLocally:validTargets];
}

- (void)removeSessionsFromListLocally:(NSArray *)targets {
	if (!targets.count)
		return;

	NSMutableArray *remaining = [NSMutableArray arrayWithArray:self.sessions ?: [NSArray array]];
	for (NSDictionary *session in targets)
		[remaining removeObject:session];
	self.sessions = remaining;

	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(refresh)
											   object:nil];
	[self performSelector:@selector(refresh) withObject:nil afterDelay:1.0];
}

- (void)performTerminateAll {
	NSDictionary *current = [self currentSession];
	self.sessions = current ? [NSArray arrayWithObject:current] : [NSArray array];
	[self refreshScreenIfAttached];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] terminateAllOtherSessionsWithCompletion:^(BOOL ok) {
		TGSessionsDataSource *strongSelf = weakSelf;
		[strongSelf refresh];
		if (!ok && strongSelf)
			[TGSnackbar showInView:[strongSelf sheetHostView]
							  text:TGStr_AuthSessions_TerminateAllSessionsFailed()
						   seconds:2
						  onCommit:nil];
	}];
}

- (void)confirmTerminateAll {
	if (![self hasOthers])
		return;

	__weak typeof(self) weakSelf = self;
	UIAlertView *confirm = [[TGAlertView alloc]
			initWithTitle:TGStr_AuthSessions_TerminateOtherSessionsConfirmTitle()
				  message:TGStr_AuthSessions_TerminateOtherSessionsConfirmText()
		cancelButtonTitle:TGStr_Common_Cancel()
			okButtonTitle:TGStr_AuthSessions_TerminateOtherSessions()
		  completionBlock:^(bool okButtonPressed) {
			  __strong typeof(weakSelf) strongSelf = weakSelf;
			  if (!strongSelf || !okButtonPressed)
				  return;
			  [strongSelf performTerminateAll];
		  }];
	[confirm show];
}

- (void)showTtlPicker {
	NSMutableArray *actions = [NSMutableArray array];
	for (NSNumber *option in [self ttlOptions]) {
		NSInteger days = [option integerValue];
		NSString *title = [self ttlTitleForDays:days];
		if (days == self.ttlDays)
			title = [NSString stringWithFormat:@"%@ ✓", title];
		[actions addObject:[[TGActionSheetAction alloc]
							   initWithTitle:title
									  action:[NSString stringWithFormat:@"ttl%d", (int)days]]];
	}
	[actions addObject:[[TGActionSheetAction alloc]
						   initWithTitle:TGStr_Common_Cancel()
								  action:@"cancel"
									type:TGActionSheetActionTypeCancel]];

	__weak typeof(self) weakSelf = self;
	self.currentActionSheet = [[TGActionSheet alloc]
		initWithTitle:TGStr_AuthSessions_TerminateIfAwayFor()
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  __strong typeof(weakSelf) strongSelf = weakSelf;
			  strongSelf.currentActionSheet = nil;
			  if (![action hasPrefix:@"ttl"])
				  return;
			  NSInteger days = [[action substringFromIndex:3] integerValue];
			  if (days <= 0 || days == strongSelf.ttlDays)
				  return;
			  NSInteger previous = strongSelf.ttlDays;
			  strongSelf.ttlDays = days;
			  [strongSelf refreshScreenIfAttached];
			  [[TGClient shared] setInactiveSessionTtlDays:days completion:^(BOOL ok) {
				  __strong typeof(weakSelf) innerSelf = weakSelf;
				  if (ok || !innerSelf)
					  return;
				  innerSelf.ttlDays = previous;
				  [innerSelf refreshScreenIfAttached];
				  [TGSnackbar showInView:[innerSelf sheetHostView]
									text:TGStr_Toast_CouldNotChangeSessionTimeout()
								 seconds:2
								onCommit:nil];
			  }];
		  }
			   target:self];
	UIView *hostView = [self sheetHostView];
	[self.currentActionSheet tg_showFromRect:CGRectMake(CGRectGetMidX(hostView.bounds), CGRectGetMidY(hostView.bounds), 1, 1)
									  inView:hostView];
}

- (void)rejectNonLoginQrCode {
	[self.scanner resumeScanning];
	UIAlertView *notALoginCode = [[UIAlertView alloc]
			initWithTitle:nil
				  message:TGStr_AuthSessions_AddDevice_NotALoginCode()
				 delegate:nil
		cancelButtonTitle:TGStr_Common_OK()
		otherButtonTitles:nil];
	[notALoginCode show];
}

- (void)confirmLoginLink:(NSString *)link {
	if (!link.length) {
		[self.scanner resumeScanning];
		return;
	}

	__weak typeof(self) weakSelf = self;
	UIAlertView *confirm = [[TGAlertView alloc]
			initWithTitle:TGStr_AuthSessions_AddDevice_ConfirmTitle()
				  message:TGStr_AuthSessions_AddDevice_ConfirmText()
		cancelButtonTitle:TGStr_Common_Cancel()
			okButtonTitle:TGStr_AuthConfirmation_LogIn()
		  completionBlock:^(bool okButtonPressed) {
			  __strong typeof(weakSelf) strongSelf = weakSelf;
			  if (!strongSelf)
				  return;
			  if (!okButtonPressed) {
				  [strongSelf.scanner resumeScanning];
				  return;
			  }
			  [strongSelf performLoginLinkConfirmation:link];
		  }];
	[confirm show];
}

- (void)performLoginLinkConfirmation:(NSString *)link {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] confirmQrCodeLogin:link completion:^(NSDictionary *session) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!session) {
			[strongSelf.scanner resumeScanning];
			UIAlertView *stale = [[UIAlertView alloc]
					initWithTitle:nil
						  message:TGStr_AuthSessions_AddDevice_InvalidQRCode()
						 delegate:nil
				cancelButtonTitle:TGStr_Common_OK()
				otherButtonTitles:nil];
			[stale show];
			return;
		}
		UIViewController *controller = strongSelf.controller;
		[controller.navigationController popToViewController:controller animated:YES];
		[strongSelf refresh];
		[strongSelf showLoginSuccessToastForSession:session];
	}];
}

- (void)showLoginSuccessToastForSession:(NSDictionary *)session {
	if (!self.controller.isViewLoaded)
		return;
	[self dismissLoginToastAnimated:NO];

	UIView *host = [self sheetHostView];
	if (!host)
		return;

	NSString *appName = session[@"appName"];
	if (![appName isKindOfClass:[NSString class]] || !appName.length)
		appName = session[@"deviceModel"];
	if (![appName isKindOfClass:[NSString class]] || !appName.length)
		appName = TGStr_Settings_Devices();
	BOOL passwordPending = [session[@"isPasswordPending"] boolValue];

	CGFloat width = host.bounds.size.width - 24;
	UIView *toast = [[UIView alloc] initWithFrame:CGRectZero];
	toast.bounds = CGRectMake(0, 0, width, 64);
	toast.center = CGPointMake(host.bounds.size.width / 2, host.bounds.size.height - 44);
	toast.autoresizingMask = UIViewAutoresizingFlexibleTopMargin |
		UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
	toast.backgroundColor = [UIColor colorWithWhite:0 alpha:0.85f];
	toast.layer.cornerRadius = 10;
	toast.clipsToBounds = YES;
	toast.alpha = 0;

	UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(14, 9, width - 100, 20)];
	title.text = passwordPending
		? TGStr_AuthSessions_PasswordPendingTitle()
		: TGStr_AuthSessions_AddedDeviceTitle();
	title.font = [UIFont boldSystemFontOfSize:14];
	title.textColor = [UIColor whiteColor];
	title.backgroundColor = [UIColor clearColor];
	[toast addSubview:title];

	UILabel *subtitle = [[UILabel alloc] initWithFrame:CGRectMake(14, 31, width - 100, 20)];
	subtitle.text = passwordPending
		? TGStr_AuthSessions_PasswordPendingText()
		: appName;
	subtitle.font = [UIFont systemFontOfSize:13];
	subtitle.textColor = [UIColor colorWithWhite:1 alpha:0.7f];
	subtitle.backgroundColor = [UIColor clearColor];
	[toast addSubview:subtitle];

	UIButton *terminate = [UIButton buttonWithType:UIButtonTypeCustom];
	terminate.frame = CGRectMake(width - 84, 0, 84, toast.bounds.size.height);
	terminate.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
	[terminate setTitle:TGStr_AuthSessions_AddedDeviceTerminate() forState:UIControlStateNormal];
	[terminate setTitleColor:[UIColor colorWithRed:1.0f green:0.27f blue:0.23f alpha:1.0f]
					 forState:UIControlStateNormal];
	terminate.titleLabel.font = [UIFont boldSystemFontOfSize:14];
	[terminate addTarget:self action:@selector(loginToastTerminateTapped)
		forControlEvents:UIControlEventTouchUpInside];
	[toast addSubview:terminate];

	[host addSubview:toast];
	self.loginToastView = toast;
	self.loginToastSessionId = [session[@"id"] longLongValue];

	[UIView animateWithDuration:0.2 animations:^{ toast.alpha = 1; }];
	[self performSelector:@selector(autoDismissLoginToast) withObject:nil afterDelay:5.0];
}

- (void)autoDismissLoginToast {
	[self dismissLoginToastAnimated:YES];
}

- (void)dismissLoginToastAnimated:(BOOL)animated {
	UIView *toast = self.loginToastView;
	if (!toast)
		return;
	self.loginToastView = nil;
	self.loginToastSessionId = 0;
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(autoDismissLoginToast)
											   object:nil];
	if (!animated) {
		[toast removeFromSuperview];
		return;
	}
	[UIView animateWithDuration:0.2
		animations:^{ toast.alpha = 0; }
		completion:^(BOOL done) { [toast removeFromSuperview]; }];
}

- (void)loginToastTerminateTapped {
	long long sessionId = self.loginToastSessionId;
	[self dismissLoginToastAnimated:YES];
	if (!sessionId)
		return;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] terminateSession:sessionId completion:^(__unused BOOL ok) {
		[weakSelf refresh];
	}];
}

- (void)scanLoginCode {
	TGQRViewController *scanner = [[TGQRViewController alloc] init];
	scanner.deviceLinkSubject = YES;
	__weak typeof(self) weakSelf = self;
	scanner.onCode = ^BOOL(NSString *payload) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return NO;
		if (!TGTextIsLoginConfirmationLink(payload)) {
			[strongSelf rejectNonLoginQrCode];
			return YES;
		}
		[strongSelf confirmLoginLink:payload];
		return YES;
	};
	self.scanner = scanner;
	[self.controller.navigationController pushViewController:scanner animated:YES];
}

#pragma mark - TGSessionDetailDelegate

- (void)sessionDetailDidChangeSessions:(__unused TGSessionDetailViewController *)controller {
	[self refresh];
}

- (void)sessionDetail:(__unused TGSessionDetailViewController *)controller didTerminateSession:(NSDictionary *)session {
	[self removeSessionsFromListLocally:[NSArray arrayWithObject:session]];
	[self refreshScreenIfAttached];
}

@end
