#import <UIKit/UIKit.h>
#import "TGChatListScreen.h"

@class TGChatListViewController;
@class TGChatListRowData;

@interface TGChatListDataSource : NSObject <TGChatListScreenSource>

@property (nonatomic, weak) TGChatListViewController *controller;

- (TGChatListRowData *)dataForChat:(NSDictionary *)chat search:(BOOL)search;
- (TGChatListRowData *)dataForHeaderKind:(NSString *)kind plain:(BOOL)plain;

@end
