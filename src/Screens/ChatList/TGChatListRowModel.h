#import <Foundation/Foundation.h>

@class TDChat;
@class TGChatListRowData;

@interface TGChatListRowModel : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isHeader;
@property (nonatomic, assign) BOOL isPinned;
@property (nonatomic, assign) BOOL isChat;
@property (nonatomic, assign) BOOL isSearch;
@property (nonatomic, copy) NSString *headerKind;
@property (nonatomic, copy) NSString *removeTitle;
@property (nonatomic, assign) BOOL canRemove;
@property (nonatomic, strong) TDChat *chat;
@property (nonatomic, strong) TGChatListRowData *data;

@end
