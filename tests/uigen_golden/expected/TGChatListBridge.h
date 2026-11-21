#import <Foundation/Foundation.h>
#import "TGChatListContent.h"

@protocol TGChatListItem <NSObject>

@property (nonatomic, readonly, assign) BOOL canRemove;
@property (nonatomic, readonly, strong) id data;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isChat;
@property (nonatomic, readonly, assign) BOOL isHeader;
@property (nonatomic, readonly, assign) BOOL isPinned;
@property (nonatomic, readonly, assign) BOOL isSearch;
@property (nonatomic, readonly, copy) NSString *removeTitle;

@end

@protocol TGChatListBridge <NSObject>

- (TGChatListContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (BOOL)hasHeaders;
- (BOOL)hasPinned;
- (BOOL)canReorderPinned;
- (BOOL)hasChats;
- (BOOL)hasSearch;
- (void)movePinned:(NSInteger)from to:(NSInteger)to;
- (void)selectItem:(id<TGChatListItem>)item;
- (void)removeItem:(id<TGChatListItem>)item;

@end
