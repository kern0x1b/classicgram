#import "TGSessionDetailDataSource.h"
#import "TGSessionDetailViewController.h"
#import "TGTableScreenController.h"
#import "TGTableRow.h"
#import "TGActionSheet.h"
#import "TGSnackbar.h"
#import "TGClient+Sessions.h"
#import "TGClient+TDSenders.h"
#import "TGDateUtils.h"
#import "TGSessionText.h"
#import "TGStrings.h"
#import "TDLib.h"

@interface TGSessionDetailDataSource ()

@property (nonatomic, strong) TDSession *session;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;

@end

@implementation TGSessionDetailDataSource

- (instancetype)initWithSession:(TDSession *)session {
	self = [super init];
	if (self)
		_session = session;
	return self;
}

- (TGTableRow *)infoRowWithIdentifier:(NSString *)identifier title:(NSString *)title detail:(NSString *)detail {
	TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier title:title detail:detail copyable:NO];
	return [row styledWithTitleStyle:TGTableTextStyleBold17
						 detailStyle:TGTableTextStyleRegular16
						 detailLines:1
						   disclosed:NO];
}

- (NSArray *)infoRows {
	TDSession *session = self.session;
	NSMutableArray *rows = [NSMutableArray array];
	NSString *application = TGSessionApplicationText(session.applicationName, session.applicationVersion);
	if (application.length)
		[rows addObject:[self infoRowWithIdentifier:@"info.application" title:TGStr_AuthSessions_View_Application() detail:application]];
	if (session.deviceModel.length)
		[rows addObject:[self infoRowWithIdentifier:@"info.device" title:TGStr_AuthSessions_View_Device() detail:session.deviceModel]];
	NSString *platform = TGSessionPlatformText(session.platform, session.systemVersion);
	if (platform.length)
		[rows addObject:[self infoRowWithIdentifier:@"info.os" title:TGStr_AuthSessions_View_OS() detail:platform]];
	if (session.ipAddress.length)
		[rows addObject:[self infoRowWithIdentifier:@"info.ip" title:TGStr_AuthSessions_View_IP() detail:session.ipAddress]];
	if (session.location.length)
		[rows addObject:[self infoRowWithIdentifier:@"info.location" title:TGStr_AuthSessions_View_Location() detail:session.location]];
	if (session.logInDate > 0)
		[rows addObject:[self infoRowWithIdentifier:@"info.login" title:TGStr_AuthSessions_LoggedInAt()
											 detail:[TGDateUtils stringForFullDateAndTime:session.logInDate]]];
	if (!session.isCurrent && session.lastActiveDate > 0)
		[rows addObject:[self infoRowWithIdentifier:@"info.seen" title:TGStr_AuthSessions_LastActiveAt()
											 detail:[TGDateUtils stringForFullDateAndTime:session.lastActiveDate]]];
	return rows;
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] tdGetActiveSessionsWithCompletion:^(TDSessions *sessions, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		for (TDSession *session in sessions.sessions) {
			if (session.identifier == strongSelf.session.identifier) {
				strongSelf.session = session;
				break;
			}
		}
		[strongSelf.controller refreshScreen];
	}];
}

- (void)dismissSheet {
	if (self.currentActionSheet) {
		NSInteger cancelIndex = self.currentActionSheet.cancelButtonIndex;
		[self.currentActionSheet dismissWithClickedButtonIndex:cancelIndex animated:NO];
		self.currentActionSheet = nil;
	}
}

- (UIView *)sheetHostView {
	UIViewController *controller = self.controller;
	if (controller.navigationController.view)
		return controller.navigationController.view;
	return controller.view;
}

- (BOOL)isOtherDevice {
	return !self.session.isCurrent;
}

- (NSString *)unconfirmedFooter {
	return self.session.isUnconfirmed ? TGStr_AuthSessions_NotConfirmedYet() : nil;
}

- (void)setAcceptsCalls:(BOOL)accepts {
	[self applyAcceptsCalls:accepts acceptsSecrets:self.session.canAcceptSecretChats];
}

- (void)setAcceptsSecrets:(BOOL)accepts {
	[self applyAcceptsCalls:self.session.canAcceptCalls acceptsSecrets:accepts];
}

- (void)applyAcceptsCalls:(BOOL)calls acceptsSecrets:(BOOL)secrets {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setSession:self.session.identifier
				   canAcceptCalls:calls
				 canAcceptSecrets:secrets
					   completion:^(BOOL ok) {
						   __strong typeof(weakSelf) strongSelf = weakSelf;
						   if (!strongSelf)
							   return;
						   if (ok) {
							   [strongSelf reload];
							   return;
						   }
						   [strongSelf.controller refreshScreen];
						   [TGSnackbar showInView:[strongSelf sheetHostView]
											 text:TGStr_Toast_CouldNotChangeSessionSettings()
										  seconds:2
										 onCommit:nil];
					   }];
}

- (void)confirmSession {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] tdConfirmSessionOkWithSessionId:self.session.identifier completion:^(BOOL ok, __unused TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!ok) {
			[TGSnackbar showInView:[strongSelf sheetHostView]
							  text:TGStr_Toast_CouldNotConfirmSession()
						   seconds:2
						  onCommit:nil];
			return;
		}
		TGSessionDetailViewController *controller = strongSelf.controller;
		[controller.detailDelegate sessionDetailDidChangeSessions:controller];
		[strongSelf reload];
	}];
}

- (void)performTerminate {
	__weak typeof(self) weakSelf = self;
	TGSessionDetailViewController *controller = self.controller;
	id<TGSessionDetailDelegate> delegate = controller.detailDelegate;
	TDSession *session = self.session;
	[[TGClient shared] tdTerminateSessionOkWithSessionId:session.identifier completion:^(BOOL ok, __unused TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!ok) {
			if (strongSelf)
				[TGSnackbar showInView:[strongSelf sheetHostView]
								  text:TGStr_AuthSessions_TerminateSessionFailed()
							   seconds:2
							  onCommit:nil];
			return;
		}
		[delegate sessionDetail:controller didTerminateSession:session];
		[controller.navigationController popViewControllerAnimated:YES];
	}];
}

- (void)confirmTerminate {
	TGActionSheetAction *terminate = [[TGActionSheetAction alloc]
		initWithTitle:TGStr_AuthSessions_TerminateSession()
			   action:@"terminate"
				 type:TGActionSheetActionTypeDestructive];
	TGActionSheetAction *cancel = [[TGActionSheetAction alloc]
		initWithTitle:TGStr_Common_Cancel()
			   action:@"cancel"
				 type:TGActionSheetActionTypeCancel];
	NSArray *actions = [NSArray arrayWithObjects:terminate, cancel, nil];

	__weak typeof(self) weakSelf = self;
	self.currentActionSheet = [[TGActionSheet alloc]
		initWithTitle:nil
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  __strong typeof(weakSelf) strongSelf = weakSelf;
			  strongSelf.currentActionSheet = nil;
			  if ([action isEqualToString:@"terminate"])
				  [strongSelf performTerminate];
		  }
			   target:self];
	UIView *hostView = [self sheetHostView];
	[self.currentActionSheet tg_showFromRect:CGRectMake(CGRectGetMidX(hostView.bounds), CGRectGetMidY(hostView.bounds), 1, 1)
									  inView:hostView];
}

@end
