#import <Foundation/Foundation.h>
#import "TGChatFolderLinkPreviewBridge.h"

@class NSDictionary;

@protocol TGChatFolderLinkPreviewListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (BOOL)isSelectedModel:(NSDictionary *)model;
- (NSString *)screenTitle;
- (NSString *)joinTitle;
- (BOOL)canJoin;
- (BOOL)needsJoinAction;
- (NSString *)missingTitle;
- (NSString *)addedText;
- (void)joinPressed;

@end

@interface TGChatFolderLinkPreviewListItem : NSObject <TGChatFolderLinkPreviewItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) long long chatId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGChatFolderLinkPreviewListBridge : NSObject <TGChatFolderLinkPreviewBridge>

@property (nonatomic, weak) id<TGChatFolderLinkPreviewListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
