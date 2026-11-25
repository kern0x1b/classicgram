#import "TGClient.h"
#import "TGUpdateRoutes.h"

@class TDAuthorizationState;
@class TDError;
@class TDFile;
@class TDUpdate;
@class TDUpdateChatAction;
@class TDUpdateFile;
@class TDUpdateMessageInteractionInfo;
@class TDUpdateChatBlockList;
@class TDUpdateChatFolders;
@class TDUpdateConnectionState;
@class TDUpdateDeleteMessages;
@class TDUpdateNewMessage;
@class TDUpdateOption;
@class TDUpdatePoll;
@class TDUpdateSupergroup;
@class TDUpdateSupergroupFullInfo;
@class TDUpdateUser;
@class TDUpdateUserFullInfo;
@class TDUpdateUserStatus;
@class TDUser;

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (UpdateHandling)

- (void)failPendingRequests:(NSString *)reason;
- (void)sweepPendingRequests;
- (void)startPendingSweepTimer;
- (void)handleUpdate:(NSDictionary *)obj;
- (void)handleUpdate:(NSDictionary *)obj preparedUpdate:(nullable TDUpdate *)preparedUpdate prepared:(BOOL)prepared;
- (void)dispatchUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed group:(TGUpdateGroup)group;
- (void)handleUpdateOption:(TDUpdateOption *)update;
- (void)handleMeUser:(TDUser *)user;
- (void)handleUpdateUser:(TDUpdateUser *)update;
- (void)handleUpdateUserFullInfo:(TDUpdateUserFullInfo *)update;
- (void)handleUpdateChatBlockList:(TDUpdateChatBlockList *)update;
- (void)handleUpdateMessageInteractionInfo:(TDUpdateMessageInteractionInfo *)update;
- (void)handleUpdateNewMessage:(TDUpdateNewMessage *)update;
- (void)handleUpdateMessageSent:(TDUpdate *)update;
- (void)handleUpdateMessageContent:(TDUpdate *)update;
- (void)handleUpdateDeleteMessages:(TDUpdateDeleteMessages *)update;
- (void)handleUpdatePoll:(TDUpdatePoll *)update;
- (void)handleUpdateDownloads;
- (void)handleUpdateConnectionState:(TDUpdateConnectionState *)update;
- (TGFileState *)knownStateOfFile:(long long)fileId;
- (void)rememberStateOfFile:(TDFile *)file notify:(BOOL)notify;
- (void)handleUpdateFile:(TDUpdateFile *)update;
- (void)handleUpdateChatAction:(TDUpdateChatAction *)update;
- (void)invalidateAllChatActionTimers;
- (void)expireChatActionTimer:(NSTimer *)timer;
- (void)handleUpdateSupergroup:(TDUpdateSupergroup *)update;
- (void)handleUpdateSupergroupFullInfo:(TDUpdateSupergroupFullInfo *)update;
- (void)handleUpdateUserStatus:(TDUpdateUserStatus *)update;
- (void)handleUpdateChatFolders:(TDUpdateChatFolders *)update;
- (void)handleErrorObject:(TDError *)error;
- (void)handleAuthState:(TDAuthorizationState *)state;
- (void)flushPreInitRequests;
- (void)sendTdlibParameters;

@end

void TGUpdateSetDispatchProbe(void (^_Nullable probe)(TGUpdateGroup group));

NS_ASSUME_NONNULL_END
