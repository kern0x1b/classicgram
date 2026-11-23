#import <Foundation/Foundation.h>
#import "TGChatListBridge.h"

@class TGChatListRowModel;

@protocol TGChatListListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGChatListRowModel *)model;
- (void)removeModel:(TGChatListRowModel *)model;
- (NSString *)screenTitle;
- (BOOL)hasHeaders;
- (BOOL)hasPinned;
- (BOOL)canReorderPinned;
- (BOOL)hasChats;
- (BOOL)hasSearch;
- (void)movePinned:(NSInteger)from to:(NSInteger)to;

@end

@interface TGChatListListItem : NSObject <TGChatListItem>

@property (nonatomic, assign) BOOL canRemove;
@property (nonatomic, strong) id data;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isChat;
@property (nonatomic, assign) BOOL isHeader;
@property (nonatomic, assign) BOOL isPinned;
@property (nonatomic, assign) BOOL isSearch;
@property (nonatomic, copy) NSString *removeTitle;
@property (nonatomic, strong) TGChatListRowModel *model;

@end

@interface TGChatListListBridge : NSObject <TGChatListBridge>

@property (nonatomic, weak) id<TGChatListListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
