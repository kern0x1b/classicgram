#import "TGClient+Sessions.h"
#import "TGClient+TDSenders.h"

NSString *const TGUnconfirmedSessionDidChangeNotification = @"TGUnconfirmedSessionDidChangeNotification";

@implementation TGClient (Sessions)

- (void)setSession:(int64_t)sessionId
	  canAcceptCalls:(BOOL)canAcceptCalls
	canAcceptSecrets:(BOOL)canAcceptSecretChats
		  completion:(void (^)(BOOL ok))completion {
	[self tdToggleSessionCanAcceptCallsOkWithSessionId:sessionId
										canAcceptCalls:canAcceptCalls
											completion:^(BOOL callsOk, __unused TDError *callsError) {
												[self tdToggleSessionCanAcceptSecretChatsOkWithSessionId:sessionId
																					canAcceptSecretChats:canAcceptSecretChats
																							  completion:^(BOOL secretsOk, __unused TDError *secretsError) {
																								  if (completion)
																									  completion(callsOk && secretsOk);
																							  }];
											}];
}

@end
