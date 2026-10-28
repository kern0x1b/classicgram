#import "TGClient.h"

@class TDSession;
@class TDSessions;
@class TDError;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGUnconfirmedSessionDidChangeNotification;

@interface TGClient (Sessions)

- (void)activeSessionsWithCompletion:(void (^)(TDSessions * _Nullable sessions, TDError * _Nullable error))completion;

- (void)terminateSession:(int64_t)sessionId completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)terminateAllOtherSessionsWithCompletion:(void (^ _Nullable)(BOOL ok))completion;

- (void)confirmSession:(int64_t)sessionId completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)setSession:(int64_t)sessionId
	  canAcceptCalls:(BOOL)canAcceptCalls
	canAcceptSecrets:(BOOL)canAcceptSecretChats
		  completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)setInactiveSessionTtlDays:(int32_t)days completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)confirmQrCodeLogin:(NSString *)link
				completion:(void (^ _Nullable)(TDSession * _Nullable session))completion;

@end

NS_ASSUME_NONNULL_END
