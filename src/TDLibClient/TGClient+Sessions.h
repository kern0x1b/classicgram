#import "TGClient.h"

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGUnconfirmedSessionDidChangeNotification;

@interface TGClient (Sessions)

- (void)setSession:(int64_t)sessionId
	  canAcceptCalls:(BOOL)canAcceptCalls
	canAcceptSecrets:(BOOL)canAcceptSecretChats
		  completion:(void (^_Nullable)(BOOL ok))completion;

@end

NS_ASSUME_NONNULL_END
