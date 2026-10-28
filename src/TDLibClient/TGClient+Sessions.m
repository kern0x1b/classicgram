#import "TGClient+Sessions.h"
#import "TGClient+TypedAnswer.h"
#import "TDConfirmQrCodeAuthentication.h"
#import "TDConfirmSession.h"
#import "TDError.h"
#import "TDGetActiveSessions.h"
#import "TDSession.h"
#import "TDSessions.h"
#import "TDSetInactiveSessionTtl.h"
#import "TDTerminateAllOtherSessions.h"
#import "TDTerminateSession.h"
#import "TDToggleSessionCanAcceptCalls.h"
#import "TDToggleSessionCanAcceptSecretChats.h"

NSString *const TGUnconfirmedSessionDidChangeNotification = @"TGUnconfirmedSessionDidChangeNotification";

static TDAnswerCompletion TGSessionsAcknowledgement(void (^completion)(BOOL ok)) {
	return ^(id result, TDError *error) {
		if (completion)
			completion(!error);
	};
}

@implementation TGClient (Sessions)

- (void)activeSessionsWithCompletion:(void (^)(TDSessions *sessions, TDError *error))completion {
	[self sendFunction:[[TDGetActiveSessions alloc] init] typedCompletion:completion];
}

- (void)terminateSession:(int64_t)sessionId completion:(void (^)(BOOL ok))completion {
	[self sendFunction:[[TDTerminateSession alloc] initWithSessionId:sessionId]
		typedCompletion:TGSessionsAcknowledgement(completion)];
}

- (void)terminateAllOtherSessionsWithCompletion:(void (^)(BOOL ok))completion {
	[self sendFunction:[[TDTerminateAllOtherSessions alloc] init] typedCompletion:TGSessionsAcknowledgement(completion)];
}

- (void)confirmSession:(int64_t)sessionId completion:(void (^)(BOOL ok))completion {
	[self sendFunction:[[TDConfirmSession alloc] initWithSessionId:sessionId]
		typedCompletion:TGSessionsAcknowledgement(completion)];
}

- (void)setSession:(int64_t)sessionId
	  canAcceptCalls:(BOOL)canAcceptCalls
	canAcceptSecrets:(BOOL)canAcceptSecretChats
		  completion:(void (^)(BOOL ok))completion {
	[self sendFunction:[[TDToggleSessionCanAcceptCalls alloc] initWithSessionId:sessionId canAcceptCalls:canAcceptCalls]
		typedCompletion:^(id callsResult, TDError *callsError) {
			[self sendFunction:[[TDToggleSessionCanAcceptSecretChats alloc] initWithSessionId:sessionId
																	 canAcceptSecretChats:canAcceptSecretChats]
				typedCompletion:^(id secretsResult, TDError *secretsError) {
					if (completion)
						completion(!callsError && !secretsError);
				}];
		}];
}

- (void)setInactiveSessionTtlDays:(int32_t)days completion:(void (^)(BOOL ok))completion {
	[self sendFunction:[[TDSetInactiveSessionTtl alloc] initWithInactiveSessionTtlDays:days]
		typedCompletion:TGSessionsAcknowledgement(completion)];
}

- (void)confirmQrCodeLogin:(NSString *)link completion:(void (^)(TDSession *session))completion {
	[self sendFunction:[[TDConfirmQrCodeAuthentication alloc] initWithLink:link]
		typedCompletion:^(TDSession *session, TDError *error) {
			if (completion)
				completion(error ? nil : session);
		}];
}

@end
