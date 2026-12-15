#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (HistoryPaging)
- (void)loadOlderHistoryIfNeeded;
- (void)applyOlderHistoryPage:(NSArray *)messages olderThan:(long long)anchorId;
- (BOOL)historyWindowHoldsTheNewest;
- (BOOL)historyIsAtBottom;
- (BOOL)historyStopsShortOfTheNewest;
- (void)loadNewestHistoryAndShowIt;

@end
