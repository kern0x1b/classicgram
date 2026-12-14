#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (InlineBotAutocomplete)
- (BOOL)updateInlineBotQueryTrigger;
- (void)clearInlineBotQuery;
- (void)showInlineQueryResults:(NSArray *)results buttonText:(NSString *)buttonText;
- (void)appendInlineQueryResults:(NSArray *)results;
- (void)loadMoreInlineQueryResults;
- (int64_t)cachedInlineBotIdForUsername:(NSString *)username;
- (void)resolveInlineBotUsername:(NSString *)username;
- (void)scheduleInlineQueryForBot:(int64_t)botId query:(NSString *)query;
- (void)buildInlineQueryStrip;
- (void)sendInlineQueryResult:(TGInlineResultItem *)result;

@end
