#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Bots)
- (void)runBotMenu:(NSString *)chosen;
- (void)runBotButtonAtIndex:(NSInteger)index;
- (void)openBotWithUserId:(int64_t)userId title:(NSString *)name;
- (void)runInlineQueryForBot:(int64_t)botId query:(NSString *)query offset:(NSString *)offset;
- (void)detectBotChat;
- (void)detectGiftEligibility;
- (void)detectGroupBotCommands;
- (void)showGroupBotCommandsMenu;
- (void)runGroupBotCommandsPick:(NSInteger)index;
- (void)prefetchRecentInlineBots;
- (void)showCallbackAnswer:(TDCallbackQueryAnswer *)answer;
- (int64_t)botChatUserId;
- (void)showBotMenu;
- (BOOL)offerBotButtonsForRow:(NSInteger)row message:(TGMessagePresentation *)m;

@end
