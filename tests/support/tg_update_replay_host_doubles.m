#import <Foundation/Foundation.h>
#import "TGCall.h"
#import "TGBackgroundSession.h"
#import "TGRemoteImageView.h"
#import "TGClient+Private.h"

@implementation TGBackgroundSession

+ (instancetype)shared {
	static TGBackgroundSession *session = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		session = [[TGBackgroundSession alloc] init];
	});
	return session;
}

- (void)attachToTDLibHandle:(void *)handle {
}

- (void)releasePrimarySocket {
}

- (void)noteConnectionReady {
}

- (void)noteDataReceived {
}

- (void)applicationDidFinishLaunching:(UIApplication *)application {
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
}

@end

@implementation TGCall

- (void)callUser:(int64_t)userId video:(BOOL)video {
}

- (void)accept {
}

- (void)hangUp {
}

@end

@implementation TGRemoteImageView
@end

@implementation TGClient (UpdateReplaySeam)

- (void)saveCachedFolders {
}

- (void)send:(NSDictionary *)request {
	[self request:request deadline:0 completion:nil];
}

- (void)migrateLegacyAutoDownloadMirror {
}

- (void)loadAutosaveSettingsDefaults {
}

- (void)applyPersistedCachePolicyIfDueWithCompletion:(void (^)(long long, TDError *))completion {
	if (completion)
		completion(0, nil);
}

- (void)postChatsAndArchiveChanged {
}

- (void)dropChatsMissingFromServerList {
}

- (void)saveCachedChatsThrottled {
}

- (void)clearCachedChats {
}

- (void)flushPendingPhoneNumber {
}

- (void)sendUnguarded:(NSDictionary *)request {
}

@end
