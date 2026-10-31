#import "TGClient.h"

@class TDChat;
@class TDMessage;
@class TDSupergroup;
@class TDUpdate;

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (ChatStore)

- (nullable TDChat *)chatForId:(int64_t)chatId;
- (void)mergeChat:(TDChat *)chat;
- (void)replaceChatId:(int64_t)chatId with:(TDChat * (^)(TDChat *chat))change;
- (void)applyChatUpdate:(TDUpdate *)typed;
- (void)storeSupergroup:(TDSupergroup *)group;
- (nullable TDSupergroup *)supergroupForChat:(TDChat *)chat;
- (void)mergeForumFlagForChat:(TDChat *)chat;
- (BOOL)isForumChat:(TDChat *)chat;
- (BOOL)isAdministeredDirectMessagesChat:(TDChat *)chat;
- (NSString *)previewTextForChat:(TDChat *)chat;
- (NSString *)chatActionPhraseForChatId:(int64_t)chatId;
- (BOOL)isOnlineChat:(TDChat *)chat;
- (void)rebuildChats;
- (void)scheduleChatsChanged;

@end

NS_ASSUME_NONNULL_END
