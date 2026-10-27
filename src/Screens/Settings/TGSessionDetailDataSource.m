#import "TGSessionDetailDataSource.h"
#import "TGSessionDetailViewController.h"
#import "TGTableScreenController.h"
#import "TGTableRow.h"
#import "TGActionSheet.h"
#import "TGSnackbar.h"
#import "TGClient+Privacy.h"
#import "TGClient+Account.h"
#import "TGDateUtils.h"
#import "TGStrings.h"

@interface TGSessionDetailDataSource ()

@property (nonatomic, strong) NSDictionary *session;
@property (nonatomic, strong) NSArray *infoRows;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, assign) BOOL callsAccepted;
@property (nonatomic, assign) BOOL secretsAccepted;
@property (nonatomic, assign) BOOL current;
@property (nonatomic, assign) BOOL unconfirmed;
@property (nonatomic, assign) long long sessionId;

@end

@implementation TGSessionDetailDataSource

- (instancetype)initWithSession:(NSDictionary *)session {
	self = [super init];
	if (self) {
		_session = session ?: [NSDictionary dictionary];
		_sessionId = [_session[@"id"] longLongValue];
		[self adoptSession:_session];
	}
	return self;
}

- (NSString *)stringIn:(NSDictionary *)session forKey:(NSString *)key {
	id value = session[key];
	if (![value isKindOfClass:[NSString class]])
		return @"";
	return [value stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceCharacterSet]];
}

- (NSString *)firstStringIn:(NSDictionary *)session keys:(NSArray *)keys {
	for (NSString *key in keys) {
		NSString *value = [self stringIn:session forKey:key];
		if (value.length)
			return value;
	}
	return @"";
}

- (NSString *)dateTextIn:(NSDictionary *)session keys:(NSArray *)keys {
	long long stamp = 0;
	for (NSString *key in keys) {
		stamp = [session[key] longLongValue];
		if (stamp > 0)
			break;
	}
	if (stamp <= 0)
		return @"";
	return [TGDateUtils stringForFullDateAndTime:(int)stamp];
}

- (TGTableRow *)infoRowWithIdentifier:(NSString *)identifier title:(NSString *)title detail:(NSString *)detail {
	TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier title:title detail:detail copyable:NO];
	return [row styledWithTitleStyle:TGTableTextStyleBold17
						 detailStyle:TGTableTextStyleRegular16
						 detailLines:1
						   disclosed:NO];
}

- (void)adoptSession:(NSDictionary *)session {
	if (!session.count)
		return;
	self.session = session;
	self.callsAccepted = [session[@"canAcceptCalls"] boolValue];
	self.secretsAccepted = [session[@"canAcceptSecretChats"] boolValue];
	self.current = [session[@"isCurrent"] boolValue];
	self.unconfirmed = [session[@"isUnconfirmed"] boolValue];

	NSMutableArray *rows = [NSMutableArray array];
	NSString *app = [self firstStringIn:session keys:
			[NSArray arrayWithObjects:@"appName", @"name", nil]];
	NSString *version = [self stringIn:session forKey:@"appVersion"];
	if (app.length && version.length)
		app = [NSString stringWithFormat:@"%@ %@", app, version];
	if (app.length)
		[rows addObject:[self infoRowWithIdentifier:@"info.application" title:TGStr_AuthSessions_View_Application() detail:app]];

	NSString *device = [self stringIn:session forKey:@"deviceModel"];
	if (device.length)
		[rows addObject:[self infoRowWithIdentifier:@"info.device" title:TGStr_AuthSessions_View_Device() detail:device]];

	NSString *platform = [self firstStringIn:session keys:
			[NSArray arrayWithObjects:@"platform", @"systemVersion", nil]];
	if (platform.length)
		[rows addObject:[self infoRowWithIdentifier:@"info.os" title:TGStr_AuthSessions_View_OS() detail:platform]];

	NSString *ip = [self firstStringIn:session keys:
			[NSArray arrayWithObjects:@"ipAddress", @"ip", nil]];
	if (ip.length)
		[rows addObject:[self infoRowWithIdentifier:@"info.ip" title:TGStr_AuthSessions_View_IP() detail:ip]];

	NSString *location = [self stringIn:session forKey:@"location"];
	if (location.length)
		[rows addObject:[self infoRowWithIdentifier:@"info.location" title:TGStr_AuthSessions_View_Location() detail:location]];

	NSString *login = [self dateTextIn:session keys:
			[NSArray arrayWithObjects:@"loginDate", nil]];
	if (login.length)
		[rows addObject:[self infoRowWithIdentifier:@"info.login" title:TGStr_AuthSessions_LoggedInAt() detail:login]];

	if (!self.current) {
		NSString *seen = [self dateTextIn:session keys:
				[NSArray arrayWithObjects:@"lastActiveDate", @"lastActive", nil]];
		if (seen.length)
			[rows addObject:[self infoRowWithIdentifier:@"info.seen" title:TGStr_AuthSessions_LastActiveAt() detail:seen]];
	}
	self.infoRows = rows;
}

- (void)reload {
	if (!self.sessionId)
		return;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] sessionInfoForId:self.sessionId
							 completion:^(NSDictionary *session) {
								 __strong typeof(weakSelf) strongSelf = weakSelf;
								 if (!strongSelf || !session.count)
									 return;
								 [strongSelf adoptSession:session];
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
	return !self.current;
}

- (BOOL)acceptsCalls {
	return self.callsAccepted;
}

- (BOOL)acceptsSecrets {
	return self.secretsAccepted;
}

- (BOOL)isUnconfirmed {
	return self.unconfirmed;
}

- (NSString *)unconfirmedFooter {
	return self.unconfirmed ? TGStr_AuthSessions_NotConfirmedYet() : nil;
}

- (void)setAcceptsCalls:(BOOL)accepts {
	[self applyAcceptsCalls:accepts acceptsSecrets:self.secretsAccepted];
}

- (void)setAcceptsSecrets:(BOOL)accepts {
	[self applyAcceptsCalls:self.callsAccepted acceptsSecrets:accepts];
}

- (void)applyAcceptsCalls:(BOOL)calls acceptsSecrets:(BOOL)secrets {
	BOOL previousCalls = self.callsAccepted;
	BOOL previousSecrets = self.secretsAccepted;
	self.callsAccepted = calls;
	self.secretsAccepted = secrets;

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setSession:self.sessionId
				   canAcceptCalls:calls
				 canAcceptSecrets:secrets
					   completion:^(BOOL ok) {
						   __strong typeof(weakSelf) strongSelf = weakSelf;
						   if (ok || !strongSelf)
							   return;
						   strongSelf.callsAccepted = previousCalls;
						   strongSelf.secretsAccepted = previousSecrets;
						   [strongSelf.controller refreshScreen];
						   [TGSnackbar showInView:[strongSelf sheetHostView]
											 text:TGStr_Toast_CouldNotChangeSessionSettings()
										  seconds:2
										 onCommit:nil];
					   }];
}

- (void)confirmSession {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] confirmSession:self.sessionId completion:^(BOOL ok) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (ok) {
			strongSelf.unconfirmed = NO;
			TGSessionDetailViewController *controller = strongSelf.controller;
			[controller.detailDelegate sessionDetailDidChangeSessions:controller];
			[controller refreshScreen];
		} else {
			[TGSnackbar showInView:[strongSelf sheetHostView]
							  text:TGStr_Toast_CouldNotConfirmSession()
						   seconds:2
						  onCommit:nil];
		}
	}];
}

- (void)performTerminate {
	__weak typeof(self) weakSelf = self;
	TGSessionDetailViewController *controller = self.controller;
	id<TGSessionDetailDelegate> delegate = controller.detailDelegate;
	NSDictionary *session = self.session;
	[[TGClient shared] terminateSession:self.sessionId completion:^(BOOL ok) {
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
