#import <Foundation/Foundation.h>
#import "TGStickerSetEditorContent.h"

@protocol TGStickerSetEditorItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *emoji;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isAdd;
@property (nonatomic, readonly, assign) BOOL isSticker;
@property (nonatomic, readonly, copy) NSString *path;
@property (nonatomic, readonly, assign) BOOL pending;
@property (nonatomic, readonly, assign) long long thumbFileId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *uniqueId;

@end

@protocol TGStickerSetEditorBridge <NSObject>

- (TGStickerSetEditorContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (BOOL)showsCreate;
- (BOOL)showsActions;
- (BOOL)canCreate;
- (BOOL)isCreated;
- (NSString *)stickersFooterText;
- (void)actionsTapped;
- (void)createTapped;
- (void)move:(NSInteger)from to:(NSInteger)to;
- (void)selectItem:(id<TGStickerSetEditorItem>)item;

@end
