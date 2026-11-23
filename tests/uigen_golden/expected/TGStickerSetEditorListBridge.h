#import <Foundation/Foundation.h>
#import "TGStickerSetEditorBridge.h"

@class TGStickerSetEditorRowModel;

@protocol TGStickerSetEditorListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectStickersModel:(TGStickerSetEditorRowModel *)model;
- (NSString *)screenTitle;
- (BOOL)showsCreate;
- (BOOL)showsActions;
- (BOOL)canCreate;
- (BOOL)isCreated;
- (NSString *)stickersFooterText;
- (void)actionsTapped;
- (void)createTapped;
- (void)move:(NSInteger)from to:(NSInteger)to;

@end

@interface TGStickerSetEditorListItem : NSObject <TGStickerSetEditorItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *emoji;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isAdd;
@property (nonatomic, assign) BOOL isSticker;
@property (nonatomic, copy) NSString *path;
@property (nonatomic, assign) BOOL pending;
@property (nonatomic, assign) long long thumbFileId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *uniqueId;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGStickerSetEditorListBridge : NSObject <TGStickerSetEditorBridge>

@property (nonatomic, weak) id<TGStickerSetEditorListHandler> handler;
@property (nonatomic, copy) NSArray *fieldsModels;
@property (nonatomic, copy) NSArray *stickersModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
