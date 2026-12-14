#import "TGSessionDetailViewController.h"
#import "TGSessionDetailListBridge.h"
#import "TGSessionDetailModels.h"
#import "TGSessionDetailFields.h"
#import "TGTheme.h"
#import "TDSession.h"
#import "TGActionSheet.h"
#import "TGSnackbar.h"
#import "TGSessionsService.h"
#import "TGDateUtils.h"
#import "TGSessionText.h"
#import "TGStrings.h"
#import "TDLib.h"

@interface TGSessionDetailViewController () <TGSessionDetailListHandler>

@property (nonatomic, strong) TGSessionDetailListBridge *list;
@property (nonatomic, strong) TDSession *session;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;

@end

@implementation TGSessionDetailViewController

- (instancetype)initWithSession:(TDSession *)session {
	TGSessionDetailListBridge *list = [[TGSessionDetailListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	_session = session;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	UISwipeGestureRecognizer *back = [[UISwipeGestureRecognizer alloc]
		initWithTarget:self
				action:@selector(performSwipeBack)];
	back.direction = UISwipeGestureRecognizerDirectionRight;
	[self.tableView addGestureRecognizer:back];
}

- (void)performSwipeBack {
	if (self.navigationController.viewControllers.count > 1)
		[self.navigationController popViewControllerAnimated:YES];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self dismissSheet];
}

#pragma mark - loading

- (void)loadModelsWithCompletion:(void (^)(TGSessionDetailModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGSessionsService activeSessionsWithCompletion:^(TDSessions *sessions, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!error && sessions) {
			for (TDSession *session in sessions.sessions) {
				if (session.identifier == strongSelf.session.identifier) {
					strongSelf.session = session;
					break;
				}
			}
		}
		if (completion) {
			TGSessionDetailModels *container = [[TGSessionDetailModels alloc] init];
			container.models = [strongSelf infoModels];
			completion(container, nil);
		}
	}];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[self.list loadWithCompletion:^(NSError *error) {
		[weakSelf refreshScreen];
	}];
}

- (NSDictionary *)infoModelWithIdentifier:(NSString *)identifier title:(NSString *)title detail:(NSString *)detail {
	NSMutableDictionary *model = [NSMutableDictionary dictionaryWithDictionary:@{
		@"identifier": identifier,
		@"title": title
	}];
	if (detail)
		model[@"detail"] = detail;
	return model;
}

- (NSArray *)infoModels {
	TDSession *session = self.session;
	NSMutableArray *rows = [NSMutableArray array];
	NSString *application = TGSessionApplicationText(session.applicationName, session.applicationVersion);
	if (application.length)
		[rows addObject:[self infoModelWithIdentifier:@"info.application" title:TGStr_AuthSessions_View_Application() detail:application]];
	if (session.deviceModel.length)
		[rows addObject:[self infoModelWithIdentifier:@"info.device" title:TGStr_AuthSessions_View_Device() detail:session.deviceModel]];
	NSString *platform = TGSessionPlatformText(session.platform, session.systemVersion);
	if (platform.length)
		[rows addObject:[self infoModelWithIdentifier:@"info.os" title:TGStr_AuthSessions_View_OS() detail:platform]];
	if (session.ipAddress.length)
		[rows addObject:[self infoModelWithIdentifier:@"info.ip" title:TGStr_AuthSessions_View_IP() detail:session.ipAddress]];
	if (session.location.length)
		[rows addObject:[self infoModelWithIdentifier:@"info.location" title:TGStr_AuthSessions_View_Location() detail:session.location]];
	if (session.logInDate > 0)
		[rows addObject:[self infoModelWithIdentifier:@"info.login" title:TGStr_AuthSessions_LoggedInAt()
			detail:[TGDateUtils stringForFullDateAndTime:session.logInDate]]];
	if (!session.isCurrent && session.lastActiveDate > 0)
		[rows addObject:[self infoModelWithIdentifier:@"info.seen" title:TGStr_AuthSessions_LastActiveAt()
			detail:[TGDateUtils stringForFullDateAndTime:session.lastActiveDate]]];
	return rows;
}

#pragma mark - screen state

- (BOOL)canAcceptCalls {
	return self.session.canAcceptCalls;
}

- (BOOL)canAcceptSecrets {
	return self.session.canAcceptSecretChats;
}

- (BOOL)isOtherDevice {
	return !self.session.isCurrent;
}

- (BOOL)isUnconfirmed {
	return self.session.isUnconfirmed;
}

- (NSString *)unconfirmedFooter {
	return self.session.isUnconfirmed ? TGStr_AuthSessions_NotConfirmedYet() : nil;
}

#pragma mark - switching

- (void)setAcceptsCalls:(BOOL)accepts {
	[self applyAcceptsCalls:accepts acceptsSecrets:self.session.canAcceptSecretChats];
}

- (void)setAcceptsSecrets:(BOOL)accepts {
	[self applyAcceptsCalls:self.session.canAcceptCalls acceptsSecrets:accepts];
}

- (void)applyAcceptsCalls:(BOOL)calls acceptsSecrets:(BOOL)secrets {
	__weak typeof(self) weakSelf = self;
	[TGSessionsService setSession:self.session.identifier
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
						   [strongSelf refreshScreen];
						   [TGSnackbar showInView:[strongSelf sheetHostView]
											  text:TGStr_Toast_CouldNotChangeSessionSettings()
										   seconds:2
										  onCommit:nil];
					   }];
}

#pragma mark - actions

- (void)confirmSession {
	__weak typeof(self) weakSelf = self;
	[TGSessionsService confirmSessionWithSessionId:self.session.identifier completion:^(BOOL ok, __unused TDError *error) {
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
		[strongSelf.detailDelegate sessionDetailDidChangeSessions:strongSelf];
		[strongSelf reload];
	}];
}

- (void)performTerminate {
	__weak typeof(self) weakSelf = self;
	id<TGSessionDetailDelegate> delegate = self.detailDelegate;
	TDSession *session = self.session;
	[TGSessionsService terminateSessionWithSessionId:session.identifier completion:^(BOOL ok, __unused TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!ok) {
			if (strongSelf)
				[TGSnackbar showInView:[strongSelf sheetHostView]
								  text:TGStr_AuthSessions_TerminateSessionFailed()
							   seconds:2
							  onCommit:nil];
			return;
		}
		[delegate sessionDetail:strongSelf didTerminateSession:session];
		[strongSelf.navigationController popViewControllerAnimated:YES];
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
	[self.currentActionSheet tg_showFromRect:[self.tableView convertRect:[self rectForRowWithIdentifier:@"terminate_session"] toView:hostView]
									  inView:hostView];
}

#pragma mark - sheet

- (void)dismissSheet {
	if (self.currentActionSheet) {
		NSInteger cancelIndex = self.currentActionSheet.cancelButtonIndex;
		[self.currentActionSheet dismissWithClickedButtonIndex:cancelIndex animated:NO];
		self.currentActionSheet = nil;
	}
}

- (UIView *)sheetHostView {
	if (self.navigationController.view)
		return self.navigationController.view;
	return self.view;
}

@end
