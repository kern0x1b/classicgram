#import "tg_client_test_double.h"
#import "TDFixtures.h"
#import "TGClient+MessageContent.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDObject.h"
#import "TGChatDerivation.h"
#import "TGResultIsError.h"
#import "TDLib.h"
#import "TGMessagePresentation.h"
#import "TGFlattenContext.h"
#import "TGFlattenMessages.h"
#import "tg_flatten_message_fixture.h"

static TGClient *gTGTestSharedInstanceOverride = nil;

@interface TGClient ()
@property (nonatomic, assign) NSInteger tgTestSaveCachedChatsCallCount;
@property (nonatomic, assign) NSInteger tgTestSaveCachedFoldersCallCount;
@property (nonatomic, assign) NSInteger tgTestResetForAccountSwitchCallCount;
@property (nonatomic, assign) NSInteger tgTestResumeFromBackgroundCallCount;
@property (nonatomic, assign) NSInteger tgTestLogOutCallCount;
@property (nonatomic, strong) NSMutableArray *tgTestSentRequests;
@property (nonatomic, strong) NSMutableArray *tgTestSentCompletions;
@end

@implementation TGClient

@synthesize me = _tgTestMe;
@synthesize chats = _tgTestChats;
@synthesize archivedChats = _tgTestArchivedChats;
@synthesize authState = _tgTestAuthState;
@synthesize chatsById = _tgTestChatsById;
@synthesize userRecordsById = _tgTestUserRecordsById;
@synthesize pendingRequests = _tgTestPendingRequests;

+ (nullable TGMessagePresentation *)presentationOfMessage:(nullable TDMessage *)message {
	NSDictionary *flat = TGFlattenMessage(message.rawJSON, TGFlattenMessageFixtureContext());
	return flat ? [[TGMessagePresentation alloc] initWithMessage:message flat:flat context:[TGFlattenContext new]] : nil;
}

+ (void)setSharedInstanceForTesting:(TGClient *)override {
	gTGTestSharedInstanceOverride = override;
}

+ (instancetype)shared {
	if (gTGTestSharedInstanceOverride)
		return gTGTestSharedInstanceOverride;
	static TGClient *fallback = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		fallback = [[TGClient alloc] init];
	});
	return fallback;
}

- (BOOL)effectiveMutedForChat:(TDChat *)chat {
	return TGChatIsMuted(chat, 0);
}

- (void)saveCachedChats {
	self.tgTestSaveCachedChatsCallCount++;
}

- (void)saveCachedFolders {
	self.tgTestSaveCachedFoldersCallCount++;
}

- (void)suspendForBackgroundWithCompletion:(void (^)(void))completion {
	if (completion)
		completion();
}

- (void)resumeFromBackground {
	self.tgTestResumeFromBackgroundCallCount++;
}

- (void)resetForAccountSwitch {
	self.tgTestResetForAccountSwitchCallCount++;
}

- (void)sendFunction:(TDFunction *)function completion:(void (^_Nullable)(NSDictionary *result))completion {
	if ([function isKindOfClass:[TDLogOut class]]) {
		self.tgTestLogOutCallCount++;
		if (completion)
			completion(TDFixtureJSON(@"ok", @{}));
		return;
	}
	if (!self.tgTestSentRequests) {
		self.tgTestSentRequests = [NSMutableArray array];
		self.tgTestSentCompletions = [NSMutableArray array];
	}
	[self.tgTestSentRequests addObject:[function jsonRepresentation]];
	[self.tgTestSentCompletions addObject:completion ? (id)[completion copy] : (id)[NSNull null]];
}

- (void)request:(NSDictionary *)request
	   deadline:(NSTimeInterval)deadline
	 completion:(void (^_Nullable)(NSDictionary *))completion {
	if (!self.tgTestSentRequests) {
		self.tgTestSentRequests = [NSMutableArray array];
		self.tgTestSentCompletions = [NSMutableArray array];
	}
	[self.tgTestSentRequests addObject:request];
	[self.tgTestSentCompletions addObject:completion ? (id)[completion copy] : (id)[NSNull null]];
}

- (NSString *)placeholderTextForContentKind:(NSString *)kind {
	if ([kind isEqualToString:@"messageExpiredPhoto"])
		return TGStr_Message_ImageExpired();
	if ([kind isEqualToString:@"messageExpiredVideo"])
		return TGStr_Message_VideoExpired();
	if ([kind isEqualToString:@"messageExpiredVoiceNote"])
		return TGStr_Message_VoiceMessageExpired();
	if ([kind isEqualToString:@"messageExpiredVideoNote"])
		return TGStr_Message_VideoMessageExpired();
	if ([kind isEqualToString:@"messageUnsupported"])
		return TGStr_Conversation_UnsupportedMediaPlaceholder();
	return nil;
}

@end
