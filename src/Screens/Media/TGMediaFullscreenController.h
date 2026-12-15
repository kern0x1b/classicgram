#import <UIKit/UIKit.h>

@class TGMediaViewItem;

@interface TGMediaFullscreenController : UIViewController

@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, copy) void (^onMessageDeleted)(int64_t messageId);
@property (nonatomic, copy) void (^onShowInChat)(int64_t messageId);
@property (nonatomic, copy) void (^onOpenStickerSet)(int64_t setId);

- (instancetype)initWithItems:(NSArray<TGMediaViewItem *> *)items index:(NSInteger)index;

@end
