#import <Foundation/Foundation.h>
#import "TGChatFolderLinkPreviewContent.h"

@protocol TGChatFolderLinkPreviewItem <NSObject>

@property (nonatomic, readonly, assign) long long chatId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGChatFolderLinkPreviewBridge <NSObject>

- (TGChatFolderLinkPreviewContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (NSString *)joinTitle;
- (BOOL)canJoin;
- (BOOL)needsJoinAction;
- (NSString *)missingTitle;
- (NSString *)addedText;
- (void)joinPressed;
- (void)selectItem:(id<TGChatFolderLinkPreviewItem>)item;

@end
