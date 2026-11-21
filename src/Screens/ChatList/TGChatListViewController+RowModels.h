#import "TGChatListViewControllerInternal.h"
#import "TGChatListRowModel.h"
#import "TGChatListRowData.h"

@class TDChat;

@interface TGChatListViewController (RowModels) <TGChatListListHandler>

- (NSArray *)rowModels;
- (TGChatListRowData *)dataForHeaderKind:(NSString *)kind plain:(BOOL)plain;
- (TGChatListRowData *)dataForChat:(TDChat *)chat search:(BOOL)search;

@end
